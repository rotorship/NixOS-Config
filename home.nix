{ config, pkgs, inputs, ... }:

{
  imports = [
    inputs.niri.homeModules.niri
  ];

  home = {
    username = "iceboat";
    homeDirectory = "/home/iceboat";
    stateVersion = "24.11"; # Fixed to match standard NixOS versioning
  };

  # ---------------------------------------------------------
  # PACKAGES
  # ---------------------------------------------------------
  home.packages = with pkgs; [
    brightnessctl
    font-awesome
    nerd-fonts.iosevka
    nerd-fonts.iosevka-term
    noto-fonts
    noto-fonts-cjk-sans
    noto-fonts-color-emoji
    rustup
    wireplumber
    steamtinkerlaunch
    swayosd
    
    # Screenshot Tools
    grim           # Grabs the image
    slurp          # Selects the region
    swappy         # Edit/Annotate tool
    wl-clipboard
    yt-dlp
    fuzzel
    wlr-randr
    
    # Note: Removed xdg-desktop-portal-wlr (Conflicts with Niri)
  ];

  # ---------------------------------------------------------
  # PROGRAM CONFIGURATIONS
  # ---------------------------------------------------------
  programs = {
    home-manager.enable = true;
    
    # Terminal
    alacritty = {
      enable = true;
      settings = {
        terminal.shell.program = "zellij";
        font = {
          size = 12;
          bold = { family = "IosevkaTerm NFM"; style = "Bold"; };
          bold_italic = { family = "IosevkaTerm NFM"; style = "Bold Italic"; };
          italic = { family = "IosevkaTerm NFM"; style = "Italic"; };
          normal = { family = "IosevkaTerm NFM"; style = "Regular"; };
        };
      };
    };

    bottom.enable = true;
    firefox.enable = true;
    kickoff.enable = true;

    # Editor
    helix = {
      enable = true;
      settings = {
        theme = "tokyonight";
        keys.normal = {
          "C-a" = "select_all";
          "C-v" = [ "select_all" "paste_clipboard_after" ];
          space.i = ":toggle lsp.display-inlay-hints";
        };
        editor = {
          line-number = "relative";
          scrolloff = 30;
          true-color = true;
          bufferline = "multiple";
          color-modes = true;
          cursor-shape = {
            insert = "bar";
            normal = "block";
            select = "underline";
          };
          indent-guides = {
            render = true;
            character = "╎";
          };
          soft-wrap.enable = true;
          lsp = {
            display-messages = true;
            display-inlay-hints = true;
          };
          rulers = [ 101 ];
          statusline = {
            left = [ "mode" "spinner" "version-control" "file-name" ];
            right = [ "diagnostics" "selections" "position" ];
            mode = {
              normal = "N";
              insert = "I";
              select = "S";
            };
          };
        };
      };
    };

    # Shell Environment
    nushell = {
      enable = true;
      configFile.source = ./dotfile/config.nu;
      envFile.source = ./dotfile/env.nu;
    };
    starship = {
      enable = true;
      enableNushellIntegration = true;
      settings.directory.fish_style_pwd_dir_length = 1;
    };
    zellij = {
      enable = true;
      settings.default_shell = "nu";
    };
    zoxide = {
      enable = true;
      enableNushellIntegration = true;
    };

    # OBS Studio (With Wayland Fixes)
    obs-studio = {
      enable = true;
      plugins = with pkgs.obs-studio-plugins; [
        obs-pipewire-audio-capture
      ];
    };

    # ---------------------------------------------------------
    # NIRI CONFIGURATION (Cleaned Up)
    # ---------------------------------------------------------
    niri = {
      enable = true;
      settings = {
        outputs."eDP-1" = {
          scale = 2.0;
          mode = {
            width = 3072;
            height = 1920;
            refresh = 120.002;
          };
        };

        # CLEANED STARTUP: We trust the OS services now.
        spawn-at-startup = [
          { command = [ "xwayland-satellite" ]; }
          { 
            command = [ 
              "dbus-update-activation-environment" 
              "--systemd" 
              "DISPLAY" 
              "WAYLAND_DISPLAY" 
              "XDG_CURRENT_DESKTOP" 
            ]; 
          }
        ];

        prefer-no-csd = true;
        input.keyboard.xkb.options = "caps:escape_shifted_capslock";

        binds = with config.lib.niri.actions; {
          "Mod+T".action = spawn "alacritty";
          "Mod+D".action = spawn "kickoff";
          "Mod+Q".action = close-window;
          "Mod+Shift+E".action = quit;

          "Mod+H".action = focus-column-left;
          "Mod+L".action = focus-column-right;
          "Mod+J".action = focus-window-down;
          "Mod+K".action = focus-window-up;

          "Shift+Mod+H".action = move-column-left;
          "Shift+Mod+L".action = move-column-right;
          "Shift+Mod+J".action = move-window-down;
          "Shift+Mod+K".action = move-window-up;

          "Mod+F".action = maximize-column;
          "Mod+Shift+F".action = fullscreen-window;
          "Mod+R".action = switch-preset-column-width;

          # Brightness Keys
          "XF86MonBrightnessUp".action = spawn "swayosd-client" "--brightness" "raise";
          "XF86MonBrightnessDown".action = spawn "swayosd-client" "--brightness" "lower";

          # Volume Keys
          "XF86AudioRaiseVolume".action = spawn "swayosd-client" "--output-volume" "raise";
          "XF86AudioLowerVolume".action = spawn "swayosd-client" "--output-volume" "lower";
          "XF86AudioMute".action = spawn "swayosd-client" "--output-volume" "mute-toggle";
          "Caps_Lock".action = spawn "swayosd-client" "--caps-lock";

          # Screenshots
          "Print".action = spawn "sh" "-c" "grim -g \"$(slurp)\" - | swappy -f - -o ~/Pictures/Screenshots/";
          "Mod+Print".action = spawn "sh" "-c" "grim - | swappy -f - -o ~/Pictures/Screenshots/";
          
          # Steam Fix Bind
          "Mod+S".action = spawn "sh" "-c" "wl-copy --clear; steam";
        };
      };
    };
  };

  # ---------------------------------------------------------
  # SYSTEM SETTINGS & SERVICES
  # ---------------------------------------------------------
  
  fonts.fontconfig = {
    enable = true;
    defaultFonts = {
      emoji = [ "Font Awesome 6 Free" ];
      monospace = [ "IosevkaTerm NFM" ];
      sansSerif = [ "IosevkaTerm NFP" ];
      serif = [ "IosevkaTermSlab NFP" ];
    };
  };

  # Portal Config (Matching System Config)
  xdg.portal = {
    enable = true;
    extraPortals = [
      pkgs.xdg-desktop-portal-gnome
      pkgs.xdg-desktop-portal-gtk
    ];
    config.common.default = [ "gnome" "gtk" ]; # Force GNOME first
  };

  # Custom Steam Entry
  xdg.desktopEntries = {
    steam = {
      name = "Steam";
      exec = "${pkgs.writeShellScript "steam-stabilized" ''
        wl-copy --clear
        sleep 0.5
        ${pkgs.steam}/bin/steam %U
      ''}";
      icon = "steam";
      terminal = false;
      categories = [ "Game" ]; 
      type = "Application";
    };
  };

  home.sessionVariables = {
    STEAM_EXTRA_COMPAT_TOOLS_PATHS = "$HOME/.local/share/Steam/compatibilitytools.d";
  };

  # Background Services
  systemd.user.services = {
    xwayland-satellite = {
      Unit = {
        Description = "Xwayland Satellite (X11 Support)";
        PartOf = [ "graphical-session.target" ];
        After = [ "graphical-session.target" ];
      };
      Service = {
        ExecStart = "${pkgs.xwayland-satellite}/bin/xwayland-satellite";
        Restart = "always";
      };
      Install.WantedBy = [ "graphical-session.target" ];
    };

    swayosd = {
      Unit = {
        Description = "SwayOSD daemon";
        PartOf = [ "graphical-session.target" ];
        After = [ "graphical-session.target" ];
      };
      Service = {
        ExecStart = "${pkgs.swayosd}/bin/swayosd-server";
        Restart = "always";
      };
      Install.WantedBy = [ "graphical-session.target" ];
    };
  };
}
