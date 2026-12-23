# This is your home-manager configuration file
# Use this to configure your home environment (it replaces ~/.config/nixpkgs/home.nix)

{
  inputs,
  outputs,
  lib,
  config,
  pkgs,
  ...
}:
{
  imports = [
    ./config.nix
    ./dotfiles.nix
    ./devtools.nix
    ./gui.nix
    inputs.rex.homeManagerModules.default
  ];

  home.username = lib.mkDefault "andrew";
  home.homeDirectory = lib.mkDefault (
    if pkgs.stdenv.hostPlatform.isDarwin then "/Users/${config.home.username}" else "/home/${config.home.username}"
  );

  # Fix menu bar visibility in Hyprland
  home.sessionVariables = {
    # For GTK apps
    GTK_SHELL_SHOWS_MENUBAR = "0";
    GTK_SHELL_SHOWS_APP_MENU = "0";
  }
  // lib.optionalAttrs pkgs.stdenv.hostPlatform.isLinux {
    QT_QPA_PLATFORMTHEME = "qt5ct";
  };

  # Packages that should be installed to the user profile.
  home.packages =
    with pkgs;
    [
      comma
      zsh
      antidote # zsh plugin manager
      tmux
      neovim
      nixfmt

      # utils
      ripgrep # recursively searches directories for a regex pattern
      jq # A lightweight and flexible command-line JSON processor
      fzf # A command-line fuzzy finder
      # networking tools
      iperf3
      ldns # replacement of `dig`, it provide the command `drill`
      ipcalc # it is a calculator for the IPv4/v6 addresses
      git
      gh
      wget
      curl
      pv
      rsync
      screen
      gnused
      gnutar
      gawk
      lsof
      mtr
      dnsutils # `dig` + `nslookup`
      socat
      nmap
      file
      which
      killall
      watch
      parallel
      tio
      minicom

      # misc
      cowsay
      tree
      glow

      claude-code
      inputs.pi.packages.${pkgs.stdenv.hostPlatform.system}.pi

      # Dev
      openssl
      # https://github.com/mitchellh/zig-overlay/blob/d07b6a999f051b23ae7704f9d63a966b4b0284d1/flake.nix#L56-L60

      # TODO Linux specific
      # gdb
      # strace # system call monitoring
      # ltrace # library call monitoring

      (ruby.withPackages (
        ps: with ps; [
          rugged
          pry
          rake
        ]
      ))
    ]
    ++ lib.optionals pkgs.stdenv.hostPlatform.isLinux [
      # Qt theme configuration tools for menu bar fix (Wayland only)
      libsForQt5.qt5ct
      kdePackages.qt6ct
    ];

  programs = {
    direnv = {
      enable = true;
      enableZshIntegration = true; # see note on other shells below
      enableFishIntegration = false;
      nix-direnv.enable = true;
    };

    # zsh.enable = true; # see note on other shells below
  };

  # programs.zsh.enable = true;
  # Enable home-manager and git
  programs.git = {
    enable = true;
    signing.format = null;
  };
  programs.home-manager.enable = true;

  # Skip building the home-manager man page (its options.json triggers a store
  # context warning).
  manual.manpages.enable = false;

  # Nicely reload system units when changing configs
  systemd.user.startServices = lib.mkIf pkgs.stdenv.hostPlatform.isLinux "sd-switch";

  # Run ssh-agent as a user systemd service (Linux only). The socket lives at
  # $XDG_RUNTIME_DIR/ssh-agent and SSH_AUTH_SOCK is exported into the session,
  # so re-attaching tmux or opening a new SSH session reuses the same agent
  # instead of losing it. On Darwin the system keychain-backed agent is used.
  services.ssh-agent.enable = lib.mkIf pkgs.stdenv.hostPlatform.isLinux true;

  # Rex multiplexer: CLI + terminfo everywhere. ~/.ssh/config is a static
  # dotfile rather than programs.ssh, so skip the ssh guard; without it the
  # server doesn't claim TERM=xterm-rex. Personal server (systemd user unit)
  # on Linux only; on macOS the Rex app runs the server. Run
  # `loginctl enable-linger` to keep sessions alive across logout.
  programs.rex = {
    enable = true;
    sshGuard = false;
  };
  services.rex.enable = pkgs.stdenv.hostPlatform.isLinux && !config.dotfiles.work.enable;

  # https://nixos.wiki/wiki/FAQ/When_do_I_update_stateVersion
  home.stateVersion = "23.05";
}
