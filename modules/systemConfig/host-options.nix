{
  lib,
  pkgs,
  config,
  ...
}:

{
  options.mySystem = with lib; {
    # ========== IDENTITY ==========
    primaryUser = mkOption {
      type = types.str;
      default = "sithy";
      description = ''
        The interactive user this host is built for. Used as the default
        for options that need a user (rootless Podman, lingering) so a new
        host does not have to repeat it.
      '';
    };

    # ========== ROLE-LEVEL OPTIONS (System Configuration) ==========
    laptop = {
      enable = mkEnableOption "laptop-specific system configuration";
    };

    environment = mkOption {
      type = types.nullOr (
        types.enum [
          "hyprland"
          "plasma6"
        ]
      );
      default = null;
      description = ''
        Desktop environment selection. Defaults to null (headless) so a
        host that imports only base.nix cannot silently acquire a display
        manager. Graphical profiles set it explicitly.
      '';
    };

    cursor = {
      enable = mkEnableOption "cursor theme setup";
      package = mkOption {
        type = types.package;
        default = pkgs.bibata-cursors;
        description = "Cursor theme package";
      };
      name = mkOption {
        type = types.str;
        default = "Bibata-Modern-Classic";
        description = "Cursor theme name for GTK/Hyprland";
      };
      size = mkOption {
        type = types.int;
        default = 24;
        description = "Cursor size";
      };
    };

    # ========== SYSTEM-LEVEL FEATURES ==========
    gaming = {
      steam = mkEnableOption "Steam";
      gamescope = mkEnableOption "Gamescope nested gaming compositor";
    };

    development = {
      nixLd = mkEnableOption "nix-ld dynamic linker shim for unpatched binaries";
    };

    hardware = {
      bluetooth = mkEnableOption "Bluetooth support";

      gpu = mkOption {
        type = types.nullOr (
          types.enum [
            "amd"
            "nvidia"
            "intel"
          ]
        );
        default = null;
        description = ''
          Discrete GPU vendor for driver selection. Independent of role:
          a headless compute box can set "nvidia" without importing a
          graphical profile. null = no discrete GPU drivers (integrated
          graphics work through the kernel's modesetting driver).
        '';
      };

      nvidiaOpen = mkOption {
        type = types.bool;
        default = true;
        description = ''
          Use NVIDIA's open kernel modules instead of the proprietary
          ones. Supported on Turing and newer (RTX 20xx+); ignored when
          hardware.gpu is not "nvidia".
        '';
      };
    };

    shell = {
      zsh = mkEnableOption "Zsh shell";
    };

    networking = {
      tailscale = mkEnableOption "Tailscale client";
      networkmanager = mkEnableOption "NetworkManager network connectivity";
    };

    # ========== USER-LEVEL PACKAGE CATEGORIES ==========
    # Structure: mySystem.packages.<category>.<subcategory>.enable
    # These options control which Home Manager package modules are included
    packages = {
      base = {
        core = mkEnableOption "base core packages (git, kitty, zsh, bat)";
        cliTools = mkEnableOption "CLI utility packages (htop, ncdu, btop)";
        devTools = mkEnableOption "development tools (direnv, pkg-config, .NET SDK 10.0)";
        hermesCli = mkEnableOption "Hermes Agent CLI (from the upstream flake)";
        opencode = mkEnableOption "OpenCode terminal AI coding agent (from unstable)";
        tio = mkEnableOption "tio serial console client (from unstable)";
        lazyssh = mkEnableOption "lazyssh terminal SSH manager";
      };

      network = {
        base = mkEnableOption "network diagnostics (clinfo, dnsutils)";
        wireless = mkEnableOption "wireless tools (networkmanagerapplet)";
        bluetooth = mkEnableOption "Bluetooth tools (bluetui)";
      };

      gui = {
        base = mkEnableOption "core GUI apps (firefox, vscode)";
        multimedia = mkEnableOption "multimedia packages (vlc, spotify)";
        office = mkEnableOption "office tools (libreoffice, obsidian)";
        comms = mkEnableOption "communication apps (discord, telegram)";
        design = mkEnableOption "design software (prusa-slicer)";
        tui = mkEnableOption "terminal UI apps (ncspot)";
        rustdesk = mkEnableOption "RustDesk remote desktop client";
        podmanDesktop = mkEnableOption "Podman Desktop GUI client";
        solaar = mkEnableOption "Solaar Logitech receiver and device manager";
        headsetcontrol = mkEnableOption "headsetcontrol USB headset CLI (sidetone, battery, LED)";
      };

      gaming = {
        steam = mkEnableOption "Steam (user-level package)";
      };

      development = {
        godot = mkEnableOption "Godot game engine (from unstable)";
      };
    };

    # ========== SERVICES ==========
    services = {
      printing = mkEnableOption "CUPS printing and mDNS printer discovery";
      openssh = mkEnableOption "OpenSSH server";

      # Key-only auth is the default. A host that is not yet reachable by key
      # (a fresh board with no console) needs password auth temporarily; this
      # keeps that a per-host decision instead of an edit to the shared module.
      opensshPasswordAuthentication = mkOption {
        type = types.bool;
        default = false;
        description = ''
          Allow password authentication to the OpenSSH server. Defaults to
          false: the shared module sets PasswordAuthentication=no, and this
          option is the only supported way to relax it for one host.
        '';
      };

      ollama = {
        enable = mkEnableOption "Ollama LLM service";
        port = mkOption {
          type = types.int;
          default = 11434;
          description = "Port for Ollama service";
        };
      };

      # First-boot provisioning: the account password and the WiFi PSK are read
      # from a file on the firmware partition, applied once, then shredded. They
      # never enter this repo, the Nix store, or the image.
      firstBootProvision = {
        enable = mkEnableOption "first-boot provisioning from a secrets file on the firmware partition";

        user = mkOption {
          type = types.str;
          default = config.mySystem.primaryUser;
          defaultText = lib.literalExpression "config.mySystem.primaryUser";
          description = "Account whose password is set from the secrets file.";
        };

        secretsFile = mkOption {
          type = types.str;
          default = "/boot/firmware/nix-pi-secrets.env";
          description = ''
            Path to the secrets file, read once on first boot. Expected keys:
            NIX_PI_USER_PASSWORD, NIX_PI_WIFI_SSID, NIX_PI_WIFI_PSK. Missing
            keys are skipped, so a key-only deployment needs no file at all.
          '';
        };

        firmwareDevice = mkOption {
          type = types.str;
          default = "/dev/disk/by-label/FIRMWARE";
          description = "Device holding the firmware partition, mounted for provisioning.";
        };

        mountPoint = mkOption {
          type = types.str;
          default = "/boot/firmware";
          description = "Where the firmware partition is mounted for provisioning.";
        };

        stampFile = mkOption {
          type = types.str;
          default = "/var/lib/nix-pi-provisioned";
          description = "Marker written after a successful run; its presence skips provisioning.";
        };
      };

      podman = {
        enable = mkEnableOption "Podman container engine";
        rootless = mkOption {
          type = types.bool;
          default = true;
          description = "Run Podman rootless as `user` (least privilege). Set to false to use the system-wide (rootful) Podman socket instead.";
        };
        user = mkOption {
          type = types.str;
          default = config.mySystem.primaryUser;
          defaultText = lib.literalExpression "config.mySystem.primaryUser";
          example = "sithy";
          description = "User that runs rootless Podman. Gets subuid/subgid ranges, lingering and the user Podman socket. Required when rootless = true.";
        };
        compose = mkOption {
          type = types.bool;
          default = true;
          description = "Install podman-compose for compose-style multi-container stacks.";
        };
      };

    };
  };
}
