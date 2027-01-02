# Bootstrap file to set ZDOTDIR
# This tells zsh to load configs from ~/.config/zsh/
export ZDOTDIR="$HOME/.config/zsh"

# TTY1でHyprlandを自動起動
if [ "$(tty)" = "/dev/tty1" ] && [ -z "$WAYLAND_DISPLAY" ]; then
  exec Hyprland
fi

# Source the actual .zshenv from .config/zsh if it exists
[ -f "$ZDOTDIR/.zshenv" ] && source "$ZDOTDIR/.zshenv"
