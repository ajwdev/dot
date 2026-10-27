{
  inputs,
  outputs,
  pkgs,
  lib,
  config,
  ...
}@args:
{
  imports = [
    inputs.hardware.nixosModules.common-cpu-amd

    ./hardware-configuration.nix

    ../common.nix
    ../users.nix
    ../desktop.nix
    ../media.nix
    ../gaming.nix
    ../virt.nix
    ../sdr.nix
    ../power.nix
    ../ups.nix
    ../_1password.nix
  ];

  boot.loader = {
    efi = {
      canTouchEfiVariables = true;
      efiSysMountPoint = "/boot";
    };
    grub = {
      efiSupport = true;
      device = "nodev";
      useOSProber = true;
      memtest86.enable = true;
      configurationLimit = 10;
    };
  };

  boot.supportedFilesystems = [
    "btrfs"
    "nfs"
  ];

  boot.kernelPackages = pkgs.linuxPackages_latest;
  # Use cambot (UTM aarch64 VM on MacBook) as a remote Nix builder.
  # Requires bridged networking in UTM and cambot reachable as cambot.local.
  # Once working, boot.binfmt.emulatedSystems can be removed.
  boot.binfmt.emulatedSystems = [ "aarch64-linux" ];
  nix.distributedBuilds = true;
  nix.buildMachines = [
    {
      hostName = "cambot.local";
      systems = [ "aarch64-linux" ];
      sshUser = "andrew";
      sshKey = "/home/andrew/.ssh/id_rsa";
      maxJobs = 4;
      speedFactor = 10;
      supportedFeatures = [
        "nixos-test"
        "benchmark"
        "big-parallel"
      ];
    }
  ];

  # Set your time zone.
  time.timeZone = "America/Chicago";

  networking.hostName = "tomservo";
  networking.networkmanager.enable = true; # Easiest to use and most distros use this by default.

  # Enable IPv6
  networking.enableIPv6 = true;

  # Enable accepting IPv6 Router Advertisements for SLAAC
  boot.kernel.sysctl = {
    "net.ipv6.conf.all.accept_ra" = 2;
    "net.ipv6.conf.default.accept_ra" = 2;
  };

  services.xserver.videoDrivers = [ "amdgpu" ];

  hardware.graphics = {
    enable = true;
    enable32Bit = true;
    extraPackages = with pkgs; [
      libva-vdpau-driver
      libvdpau-va-gl
      # rocm-opencl-icd
      # rocm-opencl-runtime
    ];
  };

  hardware.flipperzero.enable = true;

  # List packages installed in system profile. To search, run:
  environment.systemPackages = with pkgs; [
    nfs-utils
    ghidra
    wofi
    # asg
    dpdk
    blackmagic
    saleae-logic

    libimobiledevice
    ifuse # optional, to mount using 'ifuse'
    idevicerestore

    cdrkit
    (blender.override { rocmSupport = true; })
    amdgpu_top
    uhubctl # power-cycle G9 USB hub when its USB2 side wedges after KVM switch
  ];

  # Internet-exposed; key-only auth.
  services.openssh.settings = {
    PasswordAuthentication = false;
    KbdInteractiveAuthentication = false;
  };

  environment.enableDebugInfo = true;
  virtualisation.docker.enable = true;
  services.flatpak.enable = true;

  services.usbmuxd.enable = true;

  programs.ryzen-monitor-ng.enable = true;

  virtualisation.waydroid.enable = true;

  services.ollama = {
    enable = true;
    # `acceleration = "rocm"` was removed upstream; pick the package instead.
    package = pkgs.ollama-rocm;
    # 7900 XT is gfx1100 (RDNA3)
    rocmOverrideGfx = "11.0.0";
  };

  networking.nftables.enable = true;

  # https://nixos.wiki/wiki/FAQ/When_do_I_update_stateVersion
  system.stateVersion = "23.05";
}
