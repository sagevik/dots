# ~/.config/zsh/.zshrc - interactive shells only

# Cache/state dirs (test is a builtin; mkdir only runs when missing)
[[ -d $XDG_CACHE_HOME/zsh ]] || mkdir -p "$XDG_CACHE_HOME/zsh"
[[ -d $XDG_STATE_HOME/zsh ]] || mkdir -p "$XDG_STATE_HOME/zsh"

# --- Colors ---
[[ -f $ZDOTDIR/colors.zsh ]] && source "$ZDOTDIR/colors.zsh"

# Basic auto/tab complete:
zmodload zsh/complist
autoload -Uz compinit
setopt PROMPT_SUBST
compinit -d "$XDG_CACHE_HOME/zsh/zcompdump-$ZSH_VERSION"
zstyle ':completion:*' matcher-list 'm:{a-zA-Z}={A-Za-z}'
zstyle ':completion:*' menu select
_comp_options+=(globdots)		# Include hidden files.

# vi mode
bindkey -v

# ----------> Aliases <---------- #
alias reload='exec zsh'

# cd
alias ..="cd .."

# ls
alias ls="eza --color=auto --icons=never -g"
# alias ls="ls --color=auto"
alias ll="ls -l"
alias la="ls -a"
alias lc="ls | wc -l"
alias lla="ls -la"

# Git
alias ga="git add"
alias gb="git branch"
alias gc="git commit"
alias gd="git diff"
alias glods="git log --graph --pretty='%Cred%h%Creset -%C(auto)%d%Creset %s %Cgreen(%ad) %C(bold blue)<%an>%Creset' --date=short"
alias gls="git ls-files"
alias gp="git push"
alias grv="git remote -v"
alias gst="git status"

# tmux
bindkey -s '^@' "tmx\n"
alias t=tmx
alias ta="tmux attach"
alias tmls="tmux ls"
alias tmcheat="nvim -O $HOME/.config/tmux/tmux-cht-languages $HOME/.config/tmux/tmux-cht-command"

# Open document
alias op=opendoc

if [[ $HOST == jester ]]; then
    # Jotta
    alias jc="jotta-cli"
    alias jcs="jotta-cli status"
    alias jco="jotta-cli observe"
    alias jcls="jotta-cli ls Backup/$HOST"
fi

# ----------> Functions <---------- #
if [[ $HOST == p1 ]]; then
    function gauth(){
        BROWSER=workbrowser gcloud auth login
    }
fi

function pwdc() {
    print -rn -- "$PWD" | wl-copy
    notify-send "pwd" "path copied to clipboard"
}

# ----------> Yazi <---------- #
function y() {
	local tmp="$(mktemp -t "yazi-cwd.XXXXXX")" cwd
	yazi "$@" --cwd-file="$tmp"
	if cwd="$(command cat -- "$tmp")" && [ -n "$cwd" ] && [ "$cwd" != "$PWD" ]; then
		builtin cd -- "$cwd"
	fi
	rm -f -- "$tmp"
}

fzfcd() {
    [[ -z $1 ]] || return
    local selection
    selection="$(fzf --no-preview --border)"
    if [[ -d $selection ]]; then
        cd -- "$selection"
    elif [[ -f $selection ]]; then
        cd -- "${selection:h}"
    fi
}
alias f=fzfcd

# ----------> Archive Extract <---------- #
# Archives are extracted into ./<name>/ in the current directory.
# Single compressed files are decompressed next to the source, original kept.
# ex() {
#     emulate -L zsh
#     [[ -f $1 ]] || { print -u2 -- "ex: '$1' is not a file"; return 1 }
#     local src=${1:A} base=${1:t} dir
#     case $base in
#         *.(tar|tar.gz|tgz|tar.bz2|tbz2|tar.xz|txz|tar.zst|zip|7z|rar|deb|iso))
#             dir=${${base%.*}%.tar}
#             mkdir -p -- "$dir" || return
#             bsdtar -xf "$src" -C "$dir" || { rmdir -- "$dir" 2>/dev/null; return 1 } ;;
#         *.gz)  gunzip  -k -- "$src" ;;
#         *.bz2) bunzip2 -k -- "$src" ;;
#         *.xz)  unxz    -k -- "$src" ;;
#         *.zst) unzstd     -- "$src" ;;
#         *.Z)   uncompress -- "$src" ;;
#         *) print -u2 -- "ex: unsupported: $1"; return 1 ;;
#     esac
# }

# ---------- Container detection (once per shell; it can't change mid-session) ----------
_container_name() {
  if [[ -n $CONTAINER_ID ]]; then                     # set by distrobox
    print -r -- "$CONTAINER_ID"
  elif [[ -r /run/.containerenv ]]; then              # podman fallback
    local n=$(sed -n 's/^name="\(.*\)"$/\1/p' /run/.containerenv)
    print -r -- "${n:-podman}"
  elif [[ -e /.dockerenv ]]; then                     # docker fallback
    print -r -- "docker"
  fi
}
typeset -g _CTR=$(_container_name)

container_status() {
  [[ -n $_CTR ]] && print -n "%B%F{$red}(distrobox: $_CTR)%f%b "
}

# ---------- Git ----------
parse_git_dirty() {
  local s
  s=$(git status --porcelain --branch 2>/dev/null) || return
  local -a lines=("${(@f)s}") m
  local head=$lines[1] f=""
  lines=("${(@)lines[2,-1]}")

  m=(${(M)lines:#R*});        (( $#m )) && f+=" >"   # renamed
  [[ $head == *"[ahead "* ]]            && f+=" !"   # ahead of upstream
  m=(${(M)lines:#A*});        (( $#m )) && f+=" +"   # new file (staged)
  m=(${(M)lines:#\?\?*});     (( $#m )) && f+=" ?"   # untracked
  m=(${(M)lines:#(?M|M?)*});  (( $#m )) && f+=" *"   # modified (staged or not)
  m=(${(M)lines:#(?D|D?)*});  (( $#m )) && f+=" -"   # deleted (staged or not)

  print -n " [$f ]"
}

git_status() {
  local b
  b=$(git rev-parse --abbrev-ref HEAD 2>/dev/null) || return
  print -n "%B%F{$ash}(${b}$(parse_git_dirty)) "
}

# ---------- Prompt ----------
PROMPT='$(container_status)%B%F{$blue2}  %B%F{$green}%~ $(git_status)%B%F{$blue2} %b%F{$white}'

# ---------- History ----------
# zsh reads HISTFILE after .zshrc finishes; no manual reload needed.
HISTFILE="$XDG_STATE_HOME/zsh/history"
HISTSIZE=200000
SAVEHIST=200000
setopt EXTENDED_HISTORY       # timestamps + durations
setopt SHARE_HISTORY          # write immediately, import from other shells
setopt HIST_IGNORE_ALL_DUPS
setopt HIST_FIND_NO_DUPS
setopt HIST_IGNORE_SPACE

fh() {
    local mode fzf_prompt cmd
    # Determine mode and set fzf prompt
    if [[ $1 == e ]]; then
        mode="Execute"
        fzf_prompt="Execute > "
    else
        mode="Copy"
        fzf_prompt="Copy > "
    fi

    clear
    cmd=$(history 1 | fzf --height 100% --border --tac +s --prompt="$fzf_prompt")
    cmd=$(print -r -- "$cmd" | sed 's/ *[0-9]\+\*\{0,1\} *//')

    [[ -z $cmd ]] && return 0

    print -r -- "--> cmd: $cmd <--"

    if [[ $mode == Execute ]]; then
        eval "$cmd"
    else
        if [[ $XDG_SESSION_TYPE == wayland ]]; then
          print -rn -- "$cmd" | wl-copy
        else
          print -rn -- "$cmd" | xclip -selection clipboard
        fi
        notify-send "Command" "$cmd\ncopied to clipboard!"
    fi
}

# alias for execute from history
alias fhe="fh e"


# ---------- fzf ----------
# Pick a clipboard tool: Wayland or X11
if [[ -n $WAYLAND_DISPLAY ]]; then
  _fzf_clip='wl-copy'
else
  _fzf_clip='xclip -selection clipboard'   # or: xsel -ib
fi

# Not exported and not self-appended: the widgets run in this shell, and
# appending to an inherited value grows it in every nested shell.

# Ctrl-T: files. {+} = every selected item (multi-select), one per line
FZF_CTRL_T_OPTS="
  --header 'Enter: select | Alt-Enter: copy'
  --bind 'alt-enter:execute-silent(printf \"%s\n\" {+} | $_fzf_clip >/dev/null 2>&1)+abort'"

# Alt-C: directories
FZF_ALT_C_OPTS="
  --header 'Enter: select | Alt-Enter: copy'
  --bind 'alt-enter:execute-silent(printf %s {} | $_fzf_clip >/dev/null 2>&1)+abort'"

# Ctrl-R: history. {2..} drops the leading history number field
FZF_CTRL_R_OPTS="
  --header 'Enter: select | Alt-Enter: copy'
  --bind 'alt-enter:execute-silent(printf %s {2..} | $_fzf_clip >/dev/null 2>&1)+abort'"

(( $+commands[fzf] )) && source <(fzf --zsh)

# ---------- zoxide ----------
(( $+commands[zoxide] )) && eval "$(zoxide init zsh)"

# . "$HOME/.deno/env"

[[ -f $HOME/.ghcup/env ]] && source "$HOME/.ghcup/env" # ghcup-env

# Google Cloud SDK: completion only (bin dir is added in .zshenv)
[[ -f $HOME/Develop/google-cloud-sdk/completion.zsh.inc ]] && source "$HOME/Develop/google-cloud-sdk/completion.zsh.inc"

# ---------- Plugins ----------
ZSH_AUTOSUGGEST_HIGHLIGHT_STYLE="fg=#606065"
# Missing plugins (not cloned yet: run $ZDOTDIR/install_zsh_plugins) are skipped.
for _p in zsh-autosuggestions/zsh-autosuggestions.zsh \
          zsh-autoswitch-virtualenv/autoswitch_virtualenv.plugin.zsh \
          zsh-syntax-highlighting/zsh-syntax-highlighting.zsh; do   # highlighting last
    [[ -r $ZDOTDIR/plugins/$_p ]] && source "$ZDOTDIR/plugins/$_p"
done
unset _p
