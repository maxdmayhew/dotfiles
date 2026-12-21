# ~/.zshrc  (symlinked from ~/code/dotfiles/home/.zshrc)

export PATH="$HOME/.local/bin:$PATH"
# Zed is the editor (git commit, sudoedit, ...); --wait: they continue once you
# close the tab. Without a desktop (Ctrl+Alt+F2 console, ssh) fall back to vim.
if [[ -n $DISPLAY ]] && (( $+commands[zeditor] )); then
  export EDITOR="zeditor --wait"
else
  export EDITOR=vim
fi
export VISUAL="$EDITOR"
# Zed only: stop it guessing a 1.67x scale from the panel size
export GPUI_X11_SCALE_FACTOR=1
# ssh-agent runs as a systemd user service (install.sh enables it)
export SSH_AUTH_SOCK="$XDG_RUNTIME_DIR/ssh-agent.socket"

# --- history ---
HISTFILE=~/.zsh_history
HISTSIZE=50000
SAVEHIST=50000
setopt share_history hist_ignore_all_dups hist_ignore_space hist_reduce_blanks

# --- general ---
setopt autocd interactive_comments no_beep
# Ctrl+W / Ctrl+Backspace stop at / . - like bash does
WORDCHARS='*?_[]~=&;!#$%^(){}<>'

# --- completion ---
autoload -Uz compinit && compinit
zstyle ':completion:*' menu select
zstyle ':completion:*' matcher-list 'm:{a-z}={A-Z}'     # case-insensitive
zstyle ':completion:*' list-colors "${(s.:.)LS_COLORS}"

# --- keys (emacs style, like bash) ---
bindkey -e
bindkey '^[[1;5D' backward-word        # Ctrl+Left
bindkey '^[[1;5C' forward-word         # Ctrl+Right
bindkey '^[[H'    beginning-of-line    # Home
bindkey '^[[F'    end-of-line          # End
bindkey '^[[3~'   delete-char          # Delete
bindkey '^[[3;5~' kill-word            # Ctrl+Delete
autoload -Uz up-line-or-beginning-search down-line-or-beginning-search
zle -N up-line-or-beginning-search
zle -N down-line-or-beginning-search
bindkey '^[[A' up-line-or-beginning-search     # Up: history matching what's typed
bindkey '^[[B' down-line-or-beginning-search

# --- aliases ---
alias ls='ls --color=auto'
alias ll='ls -lah'
alias grep='grep --color=auto'
alias z='zeditor'

# --- prompt: user@host dir (git branch) ---
autoload -Uz vcs_info
precmd() { vcs_info }
zstyle ':vcs_info:git:*' formats ' %F{#e6762c}(%b)%f'
setopt prompt_subst
PROMPT='%F{#4a86c8}%n@%m%f %F{#d3d3d3}%~%f${vcs_info_msg_0_} %(?.%F{#6ad04a}.%F{#e05252})%#%f '

# --- plugins (from pacman; skipped if missing) ---
for p in /usr/share/zsh/plugins/zsh-autosuggestions/zsh-autosuggestions.zsh \
         /usr/share/zsh/plugins/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh; do
  [[ -r $p ]] && source "$p"
done
ZSH_AUTOSUGGEST_HIGHLIGHT_STYLE='fg=#555555'

# --- system info on every new terminal (skipped if fastfetch isn't installed) ---
[[ -o interactive ]] && (( $+commands[fastfetch] )) && fastfetch
