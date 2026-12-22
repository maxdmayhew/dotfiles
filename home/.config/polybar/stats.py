#!/usr/bin/env python3
"""Snapshot card: CPU, memory, disk and the apps using the most memory.

Shown as a notification when CPU or memory is clicked in polybar.
Click again to refresh it. `stats.py --print` writes it to the terminal.
"""
import collections
import glob
import html
import os
import shutil
import subprocess
import sys
import time

GB = 1024**3
TICKS = os.sysconf("SC_CLK_TCK")
CORES = os.cpu_count()
BLUE, ORANGE, RED, DIM = "#4a86c8", "#e6762c", "#e05252", "#5a5a5a"
NAMES = {"code": "VS Code", "zed-editor": "Zed", "Xorg": "X server", "dockerd": "Docker"}


def read(path):
    try:
        with open(path) as f:
            return f.read()
    except OSError:
        return ""


def cpu_times():
    t = [int(x) for x in read("/proc/stat").split("\n", 1)[0].split()[1:9]]
    return sum(t), t[3] + t[4]  # total, idle + iowait


def app_name(pid, comm):
    """Group helper processes by their program (all of Firefox's count as firefox)."""
    try:
        exe = os.readlink(f"/proc/{pid}/exe").removesuffix(" (deleted)")
    except OSError:
        exe = ""  # another user's process (root, docker containers)
    if "/claude/" in exe:
        return "Claude"
    name = os.path.basename(exe)
    if not name or name.startswith(("python", "bash", "node", "electron")):
        name = comm
    return NAMES.get(name, name[:1].upper() + name[1:])


def processes():
    """pid -> (comm, cpu ticks)"""
    out = {}
    for d in glob.glob("/proc/[0-9]*"):
        stat = read(d + "/stat")
        if stat:
            comm = stat[stat.index("(") + 1 : stat.rindex(")")]
            f = stat[stat.rindex(")") + 2 :].split()
            out[d[6:]] = (comm, int(f[11]) + int(f[12]))
    return out


def memory(pid):
    """PSS (shared memory split fairly) where allowed, otherwise RSS."""
    for line in read(f"/proc/{pid}/smaps_rollup").splitlines():
        if line.startswith("Pss:"):
            return int(line.split()[1]) * 1024
    rss = read(f"/proc/{pid}/statm").split()
    return int(rss[1]) * os.sysconf("SC_PAGE_SIZE") if rss else 0


def bar(pct, width=14):
    full = max(0, min(width, round(pct / 100 * width)))
    color = RED if pct >= 85 else ORANGE if pct >= 65 else BLUE
    return (f"<span foreground='{color}'>{'█' * full}</span>"
            f"<span foreground='{DIM}'>{'░' * (width - full)}</span>")


def main():
    (total0, idle0), before, t0 = cpu_times(), processes(), time.monotonic()
    time.sleep(0.5)
    (total1, idle1), after, secs = cpu_times(), processes(), time.monotonic() - t0
    cpu = 100 * (1 - (idle1 - idle0) / max(1, total1 - total0))

    mem = {k: int(v.split()[0]) * 1024 for k, v in
           (line.split(":") for line in read("/proc/meminfo").splitlines())}
    used, total = mem["MemTotal"] - mem["MemAvailable"], mem["MemTotal"]
    disk = shutil.disk_usage("/")

    temp = ""
    for d in glob.glob("/sys/class/hwmon/hwmon*"):
        if read(d + "/name").strip() in ("coretemp", "k10temp"):
            temp = f"  {int(read(d + '/temp1_input') or 0) // 1000}°C"

    apps, load = collections.Counter(), collections.Counter()
    for pid, (comm, ticks) in after.items():
        name = app_name(pid, comm)
        apps[name] += memory(pid)
        if pid in before:
            load[name] += 100 * (ticks - before[pid][1]) / TICKS / secs / CORES

    mem_pct, disk_pct = 100 * used / total, 100 * disk.used / (disk.used + disk.free)
    lines = [
        f"CPU  {bar(cpu)} {cpu:3.0f}%{temp}",
        f"Mem  {bar(mem_pct)} {mem_pct:3.0f}%  {used / GB:.1f}/{total / GB:.0f} GB",
        f"Disk {bar(disk_pct)} {disk_pct:3.0f}%  {disk.free / GB:.0f} GB free",
        "",
        f"<span foreground='#7a7a7a'>{'Top apps':<18}{'memory':>9}{'cpu':>6}</span>",
    ]
    for name, size in apps.most_common(5):
        amount = f"{size / GB:.1f} GB" if size >= GB else f"{size / 1024**2:.0f} MB"
        lines.append(f"{html.escape(f'{name[:17]:<18}')}{amount:>9}{load[name]:5.0f}%")
    body = "\n".join(lines)

    if "--print" in sys.argv:
        print(body)
        return
    subprocess.run(["notify-send", "-a", "stats", "-t", "15000",
                    "-h", "string:x-dunst-stack-tag:stats", "System", body], check=False)


main()
