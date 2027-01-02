# .zshenv - すべてのzshセッションで読み込まれる

export EDITOR=nvim

# Homebrew（Intel Mac の場合は /usr/local/bin）
export PATH="/opt/homebrew/bin:/opt/homebrew/sbin:$PATH"

# Kiro
export PATH="$HOME/.local/bin:$PATH"

# Nix
export PATH="$HOME/.nix-profile/bin:$PATH"

# direnv（flake を持つプロジェクトでは nix の言語を優先させる）
command -v direnv >/dev/null 2>&1 && eval "$(direnv hook zsh)"

# mise（すべてのツールの PATH 管理）
command -v mise >/dev/null 2>&1 && eval "$(mise activate zsh)"

# JAVA_HOME
export JAVA_HOME=/Library/Java/JavaVirtualMachines/temurin-17.jdk/Contents/Home

# Cargo
[[ -f "$HOME/.cargo/env" ]] && . "$HOME/.cargo/env"
