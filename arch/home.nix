{ config, pkgs, lib, ... }:

let
  paclear = pkgs.buildGoModule {
    pname = "paclear";
    version = "0.0.13";
    src = pkgs.fetchFromGitHub {
      owner = "orangekame3";
      repo = "paclear";
      rev = "v0.0.13";
      hash = "sha256-Q4uY5aEcQKKLxhBGzmLdOy/bLG0/hpFRkF10wA68Ic0=";
    };
    vendorHash = "sha256-VE3nnUO3A/HkaoGXef+zuPT2VubWiDfiiSils0F0l74=";
  };

  # claude-conversation-extractor: Claude Code の会話ログを Markdown 等に変換するツール
  # nixpkgs 未収録のため PyPI から自前ビルド。
  #
  # バージョンを上げるときは version と hash の2箇所を更新する。
  # hash は tarball の SHA-256 (SRI 形式)。取得方法は README.md の
  # "Nix パッケージのバージョン管理" セクションを参照。
  claude-conversation-extractor = pkgs.python3Packages.buildPythonApplication {
    pname = "claude-conversation-extractor";
    version = "1.1.2";
    pyproject = true;
    src = pkgs.fetchPypi {
      pname = "claude_conversation_extractor";
      version = "1.1.2";
      hash = "sha256-rCCqZI7fTyVfFH/7AguNxG28gUcHa/Q4y2m6voHnNa8=";
    };
    build-system = [ pkgs.python3Packages.setuptools ];
  };
in

{
  imports = [ ../mac/dev-tools.nix ]; # 旧 mise 管理の開発ツール群（mac と共有）

  nixpkgs.config.allowUnfree = true;

  # non-NixOS での GPU サポート
  targets.genericLinux.enable = true;

  home.username = "gtn-74";
  home.homeDirectory = "/home/gtn-74";
  home.stateVersion = "25.11";

  # ============================================================
  # Packages
  # ============================================================
  home.packages = with pkgs; [
    # Hyprland ecosystem
    waybar
    hyprpaper
    hypridle
    hyprlauncher
    mako            # notifications
    grim            # screenshots
    slurp           # region select for screenshots
    wl-clipboard    # clipboard

    # Media / brightness (used in hyprland keybindings)
    playerctl
    brightnessctl

    # Apps
    slack
    wezterm
    nautilus
    gnome-control-center
    nwg-dock-hyprland
    anki
    mpv

    # Fonts
    nerd-fonts.jetbrains-mono

    # CLI tools
    paclear
    ni
    deno
    ripgrep
    fd
    jq
    eza
    bat
    fzf
    gh
    jujutsu
    sheldon
    nb
    imagemagick  # snacks.nvim image display
    claude-conversation-extractor

    # Docker
    docker-compose
    lazydocker
    lazysql
  ];

  # ============================================================
  # Arch-specific configs
  # ============================================================
  # dots-hyprland本体は新PC時に setup スクリプトを1回実行する
  # ユーザーカスタマイズ部分だけをここで管理する
  home.file.".config/hypr/custom".source = ./.config/hypr/custom;

  # ============================================================
  # Shared configs (from home/ in the dotfiles repo)
  # ============================================================
  home.file.".config/nvim".source = config.lib.file.mkOutOfStoreSymlink "${config.home.homeDirectory}/dotfiles/home/.config/nvim";
  home.file.".config/git".source = ../home/.config/git;
  home.file.".config/zsh".source = ../home/.config/zsh;
  # fish: conf.d は空なので nix 管理なし（fish が直接 ~/.config/fish/ に書き込む）
  home.file.".config/wezterm".source = ../home/.config/wezterm;
  home.file.".config/sheldon".source = ../home/.config/sheldon;
  home.file.".config/zeno".source = ../home/.config/zeno;
  home.file.".config/mise".source = ../home/.config/mise;
  home.file.".config/gh".source = ../home/.config/gh;

  # ============================================================
  # Shell
  # ============================================================
  home.file.".zshenv".source = ../home/.zshenv;

  # ============================================================
  # Environment variables
  # ============================================================
  home.sessionVariables = {
    EDITOR = "nvim";
    # Wayland
    NIXOS_OZONE_WL = "1";
    MOZ_ENABLE_WAYLAND = "1";
    # XDG
    XDG_CONFIG_HOME = "$HOME/.config";
    XDG_DATA_HOME = "$HOME/.local/share";
    XDG_CACHE_HOME = "$HOME/.cache";
  };

  home.sessionPath = [
    "$HOME/.local/bin"
  ];

  programs.home-manager.enable = true;
}
