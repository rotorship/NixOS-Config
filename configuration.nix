# Edit this configuration file to define what should be installed on
# your system. Help is available in the configuration.nix(5) man page, on
# https://search.nixos.org/options and in the NixOS manual (`nixos-help`).

{ config, lib, pkgs, inputs, ... }:

{
  imports =
    [ # Include the results of the hardware scan.
      ./hardware-configuration.nix
    ];

    # Add this block anywhere in configuration.nix
  home-manager = {
    useGlobalPkgs = true;
    useUserPackages = true;
    backupFileExtension = "backup"; # This fixes the 'clobbered' error
    extraSpecialArgs = { inherit inputs; };
    users.iceboat = import ./home.nix;
  };
  # ---------------------------------------------------------
  # BOOT & KERNEL
  # ---------------------------------------------------------
  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;
  boot.kernel.sysctl = { "vm.max_map_count" = 2147483642; }; # For Gaming

  systemd.settings.Manager = {
    DefaultTimeoutStopSec = "10s";
  };

  # ---------------------------------------------------------
  # NETWORKING & TIME
  # ---------------------------------------------------------
  networking.networkmanager.enable = true;
  # networking.hostName = "nixos"; # Define your hostname.
  
  time.timeZone = "Etc/UTC";

  networking = {
    firewall = {
      allowedTCPPorts = [ 631 9100 ];
      allowedUDPPorts = [ 631 9100 ];
    };
    nameservers = [ "1.1.1.1" "9.9.9.9" ];
    networkmanager.dns = "systemd-resolved";
  };

  # ---------------------------------------------------------
  # NIX SETTINGS (Flakes & Niri Cache)
  # ---------------------------------------------------------
  nix.settings = {
    experimental-features = [ "nix-command" "flakes" ];
    substituters = [ "https://niri.cachix.org" ];
    trusted-public-keys = [ "niri.cachix.org-1:Wv0OmO7PsuocRKzfDoJ3mulSl7Z6oezYhGhR+3W2964=" ];
  };

  # ---------------------------------------------------------
  # HARDWARE & GRAPHICS
  # ---------------------------------------------------------
  hardware = {
    enableRedistributableFirmware = true;
    bluetooth = {
      enable = true;
      powerOnBoot = true;
    };
    uinput.enable = true;
    graphics = {
      enable = true;
      enable32Bit = true;
      extraPackages = with pkgs; [
        intel-media-driver
        vpl-gpu-rt
        intel-compute-runtime
      ];
    };
  };

  # ---------------------------------------------------------
  # SERVICES (Audio, Printing, Flatpak)
  # ---------------------------------------------------------
  security.rtkit.enable = true; # Recommended for PipeWire audio

  services = {
    xserver.xkb.options = "eurosign:e,caps:escape_shifted_capslock";
    flatpak.enable = true;
    
    udev.packages = with pkgs; [ game-devices-udev-rules ];
    
    pipewire = {
      enable = true;
      alsa.enable = true;
      alsa.support32Bit = true;
      pulse.enable = true;
    };

    printing = {
      enable = true;
      listenAddresses = [ "*:631" ];
      allowFrom = [ "all" ];
      browsing = true;
      defaultShared = true;
      cups-pdf = {
        enable = true;
        instances = {
          "HP_LaserJet_Secure" = {
            installPrinter = true;
          };
        };
      };
    };

    resolved = {
      enable = true;
      dnssec = "true";
      domains = ["~."];
      fallbackDns = [ "1.1.1.1" "1.0.0.1" ];
      dnsovertls = "true";
    };
  };

  # Raw Printer Service
  systemd.services.raw-printer = {
    description = "Raw Port 9100 Printer Server";
    wantedBy = [ "multi-user.target" ];
    after = [ "cups.service" ];
    path = with pkgs; [ socat cups ];
    script = ''
      socat -u TCP4-LISTEN:9100,reuseaddr,fork SYSTEM:'lp -d HP_LaserJet_Secure'
    '';
    serviceConfig = {
      Restart = "always";
      User = "root";
    };
  };

  # ---------------------------------------------------------
  # PROGRAMS & GAMING
  # ---------------------------------------------------------
  programs = {
   # niri.enable = true; # CRITICAL: Enables Niri session & variables
    git.enable = true;
    nano.enable = false;
    virt-manager.enable = true;
    
    steam = {
      enable = true;
      package = pkgs.steam.override { extraArgs = "-system-composer"; };
      remotePlay.openFirewall = true;
      dedicatedServer.openFirewall = true;
    };
    
    gamescope = {
      enable = true;
      capSysNice = false;
    };
  };

  # ---------------------------------------------------------
  # ENVIRONMENT & PACKAGES
  # ---------------------------------------------------------
  console.useXkbConfig = true;
  nixpkgs.config.allowUnfree = true;

  environment = {
    sessionVariables = {
      LIBVA_DRIVER_NAME = "iHD";
      NIXOS_OZONE_WL = "1";
      DISPLAY = ":0";
    };
    systemPackages = with pkgs; [
      helix
      virt-manager
      transmission_4-gtk
      mpv
      nemo
      nemo-fileroller
      acpi
      xwayland
      xwayland-satellite
      file-roller
      vlc
      wlr-randr
      wdisplays
      
      # Added for extraction
      p7zip 
      unzip
    ];
    pathsToLink = [
      "/share/applications"
      "/share/xdg-desktop-portal"
    ];
    variables = {
      EDITOR = "hx";
    };
  };

  # ---------------------------------------------------------
  # USERS & VIRTUALIZATION
  # ---------------------------------------------------------
  users.users.iceboat = {
    isNormalUser = true;
    extraGroups = [ "wheel" "libvirtd" "kvm" "gamemode" "input" "video"];
    home = "/home/iceboat";
  };

  virtualisation = {
    libvirtd = {
      enable = true;
      qemu = {
        package = pkgs.qemu_kvm;
        runAsRoot = true;
        swtpm.enable = true;
      };
    };
    spiceUSBRedirection.enable = true;
  };

  # ---------------------------------------------------------
  # SCREEN SHARING FIX (The Important Part)
  # ---------------------------------------------------------
  xdg.portal = {
    enable = true;
    wlr.enable = false; # Niri does not use the wlroots portal
    extraPortals = [
      pkgs.xdg-desktop-portal-gnome # The best "picker" for Niri
      pkgs.xdg-desktop-portal-gtk   # Fallback
    ];
    config = {
      common = {
        default = [ "gnome" "gtk" ];
        # Force these specific interfaces to use GNOME
        "org.freedesktop.impl.portal.ScreenCast" = "gnome";
        "org.freedesktop.impl.portal.Screenshot" = "gnome";
      };
    };
  };

  system.stateVersion = "25.11";
}

