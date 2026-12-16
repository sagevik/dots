# ~/.config/zsh/.zshenv
#
# Read by every zsh: interactive or not, login or not, including scripts.
# Keep it to plain assignments - no output, no subprocesses.

# Unique entries only; re-sourcing or nested shells cannot create duplicates.
typeset -U path PATH fpath

# XDG Base Directory Specification
export XDG_CACHE_HOME="$HOME/.cache"
export XDG_CONFIG_HOME="$HOME/.config"
export XDG_DATA_HOME="$HOME/.local/share"
export XDG_STATE_HOME="$HOME/.local/state"

# zsh sets $HOST itself; exported as HOSTNAME for scripts that expect it.
export HOSTNAME=$HOST

export GOPATH="$HOME/Develop/go"

# Prepended in this order. /etc/profile (Arch) only appends missing system
# dirs afterwards, so these stay in front.
path=(
  $HOME/Develop/google-cloud-sdk/bin
  $GOPATH/bin
  $HOME/scripts/bin
  $HOME/.local/bin          # also covers uv
  $path
)
export PATH
