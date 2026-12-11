ZINIT_HOME="${XDG_DATA_HOME:-$HOME/.local/share}/zinit/zinit.git"

# Install zinit
if [[ ! -d $ZINIT_HOME ]]; then
    mkdir -p "$(dirname $ZINIT_HOME)"
    git clone https://github.com/zdharma-continuum/zinit.git $ZINIT_HOME
fi

source $ZINIT_HOME/zinit.zsh
eval "$(starship init zsh)"

# ---------------------------------------------------------------- paths
export GOPATH="$HOME/go"
export PNPM_HOME="$HOME/.local/share/pnpm"
typeset -U path   # no duplicate PATH entries
path=(
    $HOME/.local/bin          # uv tool install … (rep)
    $PNPM_HOME
    $HOME/.dotnet/tools
    $path
    $GOPATH/bin
    $HOME/.pub-cache/bin
    $HOME/.bun/bin
    $HOME/.turso
    $HOME/.local/share/JetBrains/Toolbox/scripts
)

# ---------------------------------------------------------------- completion
zinit light zsh-users/zsh-completions

fpath=(
    $fpath
    $HOME/.local/share/zsh/generated_man_completions
    $HOME/.local/share/zsh/site-functions
    $HOME/.stripe
)
# one compinit; full security check at most once a day, cached otherwise (faster start)
autoload -Uz compinit
_stale=(~/.zcompdump(N.mh+24))
if (( $#_stale )) || [[ ! -e ~/.zcompdump ]]; then compinit -i; else compinit -C -i; fi
unset _stale
zinit cdreplay -q
source ~/.config/completion-for-pnpm.zsh

zstyle ':completion:*' matcher-list 'm:{a-z}={A-Za-z}' 'r:|[._-]=* r:|=*'   # case-insensitive, fuzzy on . _ -
zstyle ':completion:*' list-colors "${(s.:.)LS_COLORS}"
zstyle ':completion:*' menu no                      # fzf-tab draws the menu
zstyle ':completion:*:descriptions' format '[%d]'   # fzf-tab groups by these
zstyle ':completion:*:git-checkout:*' sort false
zstyle ':fzf-tab:*' use-fzf-default-opts yes
zstyle ':fzf-tab:complete:*:*' fzf-preview \
  '[[ -d $realpath ]] && ls -1 --color=always $realpath || { [[ -f $realpath ]] && bat --color=always --style=numbers --line-range=:200 $realpath }'
zstyle ':fzf-tab:*' switch-group '<' '>'

# Tab completion in an fzf list (type to filter). After compinit, before the
# plugins below that wrap widgets
zinit light Aloxaf/fzf-tab
# turbo: these load right after the first prompt shows (faster start); order kept
zinit wait lucid for \
    atload'_zsh_autosuggest_start' zsh-users/zsh-autosuggestions \
    atload'bindkey "^[[A" history-substring-search-up; bindkey "^[[B" history-substring-search-down; bindkey -M vicmd k history-substring-search-up; bindkey -M vicmd j history-substring-search-down' \
        zsh-users/zsh-history-substring-search \
    zdharma-continuum/fast-syntax-highlighting \
    wfxr/forgit   # fzf git: ga, gd, glo, gco, gss, gcb, grb… 

# ---------------------------------------------------------------- options
setopt autocd
setopt interactive_comments    # allow # comments in typed commands
bindkey -v                     # vi mode
# cursor shows the vi mode: bar = insert, block = normal
function zle-keymap-select zle-line-init {
    [[ $KEYMAP == vicmd ]] && print -n '\e[2 q' || print -n '\e[6 q'
}
zle -N zle-keymap-select; zle -N zle-line-init
# insert mode keeps the usual editing keys
bindkey -M viins '^?' backward-delete-char   # Backspace past where insert mode started
bindkey -M viins '^H' backward-delete-char
bindkey -M viins '^W' backward-kill-word
bindkey -M viins '^U' backward-kill-line
bindkey -M viins '^K' kill-line
bindkey -M viins '^A' beginning-of-line
bindkey -M viins '^E' end-of-line
# edit the command in nvim: v in normal mode, or Ctrl+X Ctrl+E
autoload -Uz edit-command-line; zle -N edit-command-line
bindkey -M vicmd v edit-command-line
bindkey -M viins '^X^E' edit-command-line
export KEYTIMEOUT=1

# History (Ctrl+R is atuin; this file still feeds Up arrow and autosuggestions)
HISTSIZE=100000
SAVEHIST=$HISTSIZE
HISTFILE=~/.zsh_history
setopt extended_history        # timestamps
setopt sharehistory
setopt hist_ignore_space       # " cmd" stays out of history
setopt hist_ignore_all_dups
setopt hist_save_no_dups
setopt hist_find_no_dups
setopt hist_reduce_blanks
setopt hist_verify             # !! / !$ expand into the prompt first; Enter runs it

# ---------------------------------------------------------------- env
export EDITOR="/usr/bin/nvim"
export VISUAL=nvim
export CHROME_EXECUTABLE="google-chrome-stable"
export PROJECT="$HOME/.config/project.sh"
export SESSIONEZ="$HOME/.config/sessionizer.sh"
export FZF_DEFAULT_COMMAND='rg --files --hidden'
export FZF_CTRL_T_COMMAND="$FZF_DEFAULT_COMMAND"
# Catppuccin Mocha, like delta/lazygit/tmux
export FZF_DEFAULT_OPTS="--height 40% --layout reverse --border rounded \
  --color=bg+:#313244,bg:-1,spinner:#f5e0dc,hl:#f38ba8,fg:#cdd6f4,header:#f38ba8,info:#cba6f7 \
  --color=pointer:#f5e0dc,marker:#b4befe,fg+:#cdd6f4,prompt:#cba6f7,hl+:#f38ba8 \
  --color=selected-bg:#45475a,border:#6c7086,label:#cdd6f4"
export FZF_CTRL_T_OPTS="--preview 'bat --color=always --style=numbers --line-range=:300 {}'"   # Ctrl+T: files
export FZF_ALT_C_COMMAND="fd --type d --hidden --exclude .git"
export FZF_ALT_C_OPTS="--preview 'ls -1 --color=always {}'"                                    # Alt+C: folders
# colored man pages
export MANPAGER="sh -c 'col -bx | bat -l man -p'"
export MANROFFOPT="-c"

# ---------------------------------------------------------------- aliases
alias ls="ls --color=auto"
alias ll="ls -lh --group-directories-first"
alias la="ls -lAh --group-directories-first"
alias rg="rg -g '!{**/node_modules/*,**/.git/*,**/venv/*,**/.venv/*}' --hidden --follow"
alias lg="lazygit"
# the few git shortcuts you used (were from oh-my-zsh)
alias gst="git status" gc="git commit" gp="git push" gl="git pull"
alias lvim="NVIM_APPNAME=lazy nvim"
alias gogrep="$GOPATH/bin/gogrep"
alias class="~/.config/class.sh"
alias proj="$PROJECT"
alias sess="$SESSIONEZ"
alias clipman="~/Git/clipman/clipman"
# ~/dotfiles is a normal git repo, linked into place with stow
alias dotfiles='git -C ~/dotfiles'
alias dotfilesadd='git -C ~/dotfiles add -A'
alias v="fd --type f --hidden --exclude .git | fzf-tmux -p | xargs --no-run-if-empty nvim"

# nv: file picker; nv DIR: picker in DIR; nv FILE: open it
function fuzzy_nvim_start {
    if [ "$#" -eq 0 ]; then
        nvim +'FzfLua files'
    elif [ -d "$1" ]; then
        nvim +"FzfLua files cwd=$1"
    else
        nvim "$@"
    fi
}
alias nv='fuzzy_nvim_start'

function kdeconnect-share {
    kdeconnect-cli --share=$(fzf) --device=a1203570_bbba_42f5_98e2_0797fa4f0f89
}
alias share="kdeconnect-share"

# y: yazi, and the shell follows to the folder you quit in
function y {
    local tmp="$(mktemp -t yazi-cwd.XXXXXX)" cwd
    yazi "$@" --cwd-file="$tmp"
    IFS= read -r -d '' cwd < "$tmp"
    [[ -n $cwd && $cwd != $PWD ]] && builtin cd -- "$cwd"
    rm -f -- "$tmp"
}

# x ARCHIVE…: unpack each (zip, 7z, rar, tar.*, iso…) into its own folder
function x {
    local f d
    for f in "$@"; do
        d="${f:t:r}"; d="${d%.tar}"
        mkdir -p -- "$d" && bsdtar -xf "$f" -C "$d" && print "$f -> $d/"
    done
}

# deleting: del moves to the trash (Thunar can restore it); rm asks once before
# removing more than 3 files or a folder
alias del="gio trash"
alias rm="rm -I"

# ---------------------------------------------------------------- tools
source <(fzf --zsh)
eval "$(zoxide init zsh --cmd cd)"
# per-project Node/Python/.NET versions + env (mise.toml / .tool-versions)
command -v mise >/dev/null && eval "$(mise activate zsh)"
# searchable shell history on Ctrl+R (Up arrow stays normal); after fzf so it owns Ctrl+R
command -v atuin >/dev/null && eval "$(atuin init zsh --disable-up-arrow)"

# ---------------------------------------------------------------- keys
bindkey "^[[1;5C" forward-word
bindkey "^[[1;5D" backward-word
# Up/Down: history containing what's typed (anywhere in the line); bound when the plugin loads
HISTORY_SUBSTRING_SEARCH_ENSURE_UNIQUE=1
bindkey '^ ' autosuggest-accept           # Ctrl+Space: take the grey suggestion

fastfetch

# Long commands (30 s+): a flyout when they end if you're on another window
# (~/.config/hypr/scripts/CmdDone.sh). Full-screen programs aren't counted.
if [[ -n $HYPRLAND_INSTANCE_SIGNATURE ]]; then
  zmodload zsh/datetime
  _cmd_done_start=0
  _cmd_done_preexec() { _cmd_done_start=$EPOCHSECONDS; _cmd_done_cmd=$1; }
  _cmd_done_precmd() {
    local st=$? took=$(( EPOCHSECONDS - _cmd_done_start ))
    (( _cmd_done_start )) || return
    _cmd_done_start=0
    (( took >= 30 )) || return
    case ${_cmd_done_cmd%% *} in
      nvim|vim|vi|ssh|tmux|less|man|htop|btop|top|lazygit|lazydocker|yazi|claude|fzf|watch|tail|journalctl|python|python3|node) return ;;
    esac
    local pid=$$
    [[ -n $TMUX ]] && pid=$(tmux display -p '#{client_pid}' 2>/dev/null || echo $$)
    ~/.config/hypr/scripts/CmdDone.sh $st $took $pid "$_cmd_done_cmd" &!
  }
  autoload -Uz add-zsh-hook
  add-zsh-hook preexec _cmd_done_preexec
  precmd_functions=(_cmd_done_precmd $precmd_functions)   # first, so $? is the command's
fi

# machine-only settings and secrets (API keys…): not in the dotfiles repo
[[ -f ~/.zshrc.local ]] && source ~/.zshrc.local

# antigravity cli: auto-accept edits
alias ag='agy --mode accept-edits'
