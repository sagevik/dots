# ~/.zshenv
#
# zsh only reads this file when ZDOTDIR is unset, i.e. for the first zsh of a
# session. Child shells (tmux panes, nested shells) inherit ZDOTDIR and read
# $ZDOTDIR/.zshenv directly, so all real settings live there.

export ZDOTDIR="$HOME/.config/zsh"
[[ -r $ZDOTDIR/.zshenv ]] && source "$ZDOTDIR/.zshenv"
