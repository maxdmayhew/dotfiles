#!/usr/bin/env python3
"""Snapshot card: CPU, memory, disk and the apps using the most memory.

Clicking CPU or memory in polybar shows it as a notification, and clicking again
closes it. It updates every few seconds while open, and nothing runs once it's
closed. `stats.py --print` writes it to the terminal once.
"""
import collections
import glob
import html
import os
import shutil
import signal
import subprocess
import sys
import time

GB = 1024**3
REFRESH = 5  # seconds between updates while the card is open
PIDFILE = os.path.join(os.environ.get("XDG_RUNTIME_DIR", "/tmp"), "polybar-stats.pid")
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


def snapshot():
    (total0, idle0), before, t0 = cpu_times(), processes(), time.monotonic()
    time.sleep(0.3)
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
    return "\n".join(lines)


def close_running():
    """If the card is already open (or about to open), close it. True if it was."""
    pid = read(PIDFILE).strip()
    if not pid or "stats.py" not in read(f"/proc/{pid}/cmdline"):
        return False
    try:
        os.kill(int(pid), signal.SIGTERM)
    except ProcessLookupError:
        return False
    return True


def show():
    send = ["notify-send", "-a", "stats", "-t", "0", "-p"]
    card = None  # id of the notification
    waiter = None  # notify-send --wait: exits when the card is closed by any means

    def stop(*_):
        sys.exit(0)

    signal.signal(signal.SIGTERM, stop)
    with open(PIDFILE, "w") as f:
        f.write(str(os.getpid()))
    try:
        waiter = subprocess.Popen([*send, "--wait", "System", snapshot()],
                                  stdout=subprocess.PIPE, text=True)
        card = waiter.stdout.readline().strip()
        while card:
            try:
                waiter.wait(REFRESH)
                break  # closed by clicking the card itself
            except subprocess.TimeoutExpired:
                body = snapshot()
            if waiter.poll() is None:
                subprocess.run([*send, "-r", card, "System", body],
                               stdout=subprocess.DEVNULL, check=False)
    finally:
        signal.signal(signal.SIGTERM, signal.SIG_IGN)
        if waiter and waiter.poll() is None:
            if card:
                subprocess.run(["gdbus", "call", "--session",
                                "--dest", "org.freedesktop.Notifications",
                                "--object-path", "/org/freedesktop/Notifications",
                                "--method", "org.freedesktop.Notifications.CloseNotification", card],
                               stdout=subprocess.DEVNULL, check=False)
            waiter.terminate()
        os.unlink(PIDFILE)


if "--print" in sys.argv:
    print(snapshot())
elif not close_running():
    show()
