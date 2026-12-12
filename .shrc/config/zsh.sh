source ~/.shrc/config/common.sh
precmd_functions+=(set_cursor_to_default)

# Rex can't see the working directory inside WSL, so report it for new tabs to open in
if [[ -n "$REX_BLOCK" && -n "$WSL_DISTRO_NAME" && -z "$TMUX" ]]; then
    function report_cwd_to_rex() {
        printf '\e]7;file://%s%s\e\\' "$HOST" "$PWD"
    }
    precmd_functions+=(report_cwd_to_rex)
fi

# History configuration
export HISTFILE=~/.zsh_history
export SAVEHIST=$HISTSIZE
export HISTDUP=erase

setopt APPEND_HISTORY
setopt SHARE_HISTORY
setopt HIST_IGNORE_SPACE
setopt HIST_IGNORE_ALL_DUPS
setopt HIST_SAVE_NO_DUPS
setopt HIST_IGNORE_DUPS
setopt HIST_FIND_NO_DUPS

# Completion styling
zstyle ':completion:*' matcher-list 'm:{a-z}={A-Za-z}'
zstyle ':completion:*' list-colors "${(s.:.)LS_COLORS}"
zstyle ':completion:*' menu no
zstyle ':fzf-tab:complete:cd:*' fzf-preview 'ls --color $realpath'
