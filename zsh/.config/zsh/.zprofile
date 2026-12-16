#
# ~/.config/zsh/.zprofile
#
# Login shells only. PATH, XDG_* and GOPATH are set in .zshenv.
#

# qt6ct is optional (arch-setup-apps desktop-extras): without it Qt apps would
# warn about a missing platform theme plugin.
(( $+commands[qt6ct] )) && export QT_QPA_PLATFORMTHEME=qt6ct

export MANGO_MENU=fuzzel

if [[ $HOST == jester ]]; then
    export NOTES_DIR="$HOME/jcsync/notes"
else
    export NOTES_DIR="$HOME/Documents/notes"
    export NOTES_DIR_PERSONAL="$HOME/personal/notes"
    export GOOGLE_APPLICATION_CREDENTIALS="$HOME/.local/state/gcreds/active.json"
fi

# Session-wide environment variables
export BROWSER="librewolf"
export EDITOR="nvim"
export VISUAL="nvim"
export LESSHISTFILE=-
export GIT_CONFIG_GLOBAL="$HOME/.config/git/.gitconfig"
export XCURSOR_SIZE=16
export LIBVIRT_DEFAULT_URI="qemu:///system"
export MANPAGER="nvim +Man!"
export MANROFFOPT="-c"
# avoid blank webview (peek.nvim)
export WEBKIT_DISABLE_COMPOSITING_MODE=1
export _JAVA_AWT_WM_NONREPARENTING=1

# fzf
export FZF_DEFAULT_OPTS=" \
    --color 'bg+:#000000,fg+:#f3b37c,pointer:#f7768e,selected-fg:#f7768e' \
    --no-preview \
    --bind 'ctrl-a:select-all,ctrl-d:deselect-all,ctrl-n:preview-page-down,ctrl-p:preview-page-up' \
    "
