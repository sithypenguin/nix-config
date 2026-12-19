# Home Manager configuration for user 'sithy'
# This file manages user-specific packages and configurations
# All feature selection is now policy-modular: profiles set mySystem options, this file imports based on those options
{
  lib,
  mySystem,
  ...
}:

let
  # Category modules grouped by purpose; each is a Home Manager module
  profiles = {
    base = {
      core = import ../../modules/packages/base/core.nix;
      cliTools = import ../../modules/packages/base/cli-tools.nix;
      devTools = import ../../modules/packages/base/dev-tools.nix;
      hermesCli = import ../../modules/packages/base/hermes-cli.nix;
      opencode = import ../../modules/packages/base/opencode.nix;
      tio = import ../../modules/packages/base/tio.nix;
      lazyssh = import ../../modules/packages/base/lazyssh.nix;
      # Fonts are system-wide; managed under modules/systemConfig/fonts.nix
    };
    network = {
      base = import ../../modules/packages/network/base.nix;
      wireless = import ../../modules/packages/network/wireless.nix;
      bluetooth = import ../../modules/packages/network/bluetooth.nix;
    };
    gui = {
      base = import ../../modules/packages/gui/base.nix;
      multimedia = import ../../modules/packages/gui/multimedia.nix;
      office = import ../../modules/packages/gui/office.nix;
      comms = import ../../modules/packages/gui/comms.nix;
      design = import ../../modules/packages/gui/design.nix;
      tui = import ../../modules/packages/gui/tui.nix;
      rustdesk = import ../../modules/packages/gui/rustdesk.nix;
      podmanDesktop = import ../../modules/packages/gui/podman-desktop.nix;
      solaar = import ../../modules/packages/gui/solaar.nix;
      headsetcontrol = import ../../modules/packages/gui/headsetcontrol.nix;
    };
    gaming = {
      steam = import ../../modules/packages/gaming/steam.nix;
    };
    development = {
      godot = import ../../modules/packages/development/godot.nix;
    };
  };

  # Build package module list based on mySystem options
  # This achieves policy modularity - each feature can be enabled/disabled by setting mySystem options in profiles
  packageModules =
    (lib.optionals mySystem.packages.base.core [ profiles.base.core ])
    ++ (lib.optionals mySystem.packages.base.cliTools [ profiles.base.cliTools ])
    ++ (lib.optionals mySystem.packages.base.devTools [ profiles.base.devTools ])
    ++ (lib.optionals mySystem.packages.base.hermesCli [ profiles.base.hermesCli ])
    ++ (lib.optionals mySystem.packages.base.opencode [ profiles.base.opencode ])
    ++ (lib.optionals mySystem.packages.base.tio [ profiles.base.tio ])
    ++ (lib.optionals mySystem.packages.base.lazyssh [ profiles.base.lazyssh ])
    ++ (lib.optionals mySystem.packages.network.base [ profiles.network.base ])
    ++ (lib.optionals mySystem.packages.network.wireless [ profiles.network.wireless ])
    ++ (lib.optionals mySystem.packages.network.bluetooth [ profiles.network.bluetooth ])
    ++ (lib.optionals mySystem.packages.gui.base [ profiles.gui.base ])
    ++ (lib.optionals mySystem.packages.gui.multimedia [ profiles.gui.multimedia ])
    ++ (lib.optionals mySystem.packages.gui.office [ profiles.gui.office ])
    ++ (lib.optionals mySystem.packages.gui.comms [ profiles.gui.comms ])
    ++ (lib.optionals mySystem.packages.gui.design [ profiles.gui.design ])
    ++ (lib.optionals mySystem.packages.gui.tui [ profiles.gui.tui ])
    ++ (lib.optionals mySystem.packages.gui.rustdesk [ profiles.gui.rustdesk ])
    ++ (lib.optionals mySystem.packages.gui.podmanDesktop [ profiles.gui.podmanDesktop ])
    ++ (lib.optionals mySystem.packages.gui.solaar [ profiles.gui.solaar ])
    ++ (lib.optionals mySystem.packages.gui.headsetcontrol [ profiles.gui.headsetcontrol ])
    ++ (lib.optionals mySystem.packages.gaming.steam [ profiles.gaming.steam ])
    ++ (lib.optionals mySystem.packages.development.godot [ profiles.development.godot ]);

  # Desktop environment-specific user modules (conditionally included by environment policy)
  envModules = (
    lib.optionals (mySystem.environment == "hyprland") [
      ../../modules/hyprland/hyprland.nix
      ../../modules/hyprland/hyprland-config.nix
    ]
  );

in
{
  imports =
    # Policy-based package modules (controlled by mySystem options set in profiles)
    packageModules
    # DE-specific user modules
    ++ envModules;

  # Allow unfree packages for Home Manager is inherited from the system
  # package set via home-manager.useGlobalPkgs in flake.nix, so it is not
  # repeated here.

  # User account settings
  home.username = "sithy";
  home.homeDirectory = "/home/sithy";

  home.pointerCursor = lib.mkIf mySystem.cursor.enable {
    enable = true;
    package = mySystem.cursor.package;
    name = mySystem.cursor.name;
    size = mySystem.cursor.size;
    gtk.enable = true;
    x11.enable = true;
  };

  home.sessionVariables = lib.mkIf mySystem.cursor.enable {
    XCURSOR_THEME = mySystem.cursor.name;
    XCURSOR_SIZE = toString mySystem.cursor.size;
    HYPRCURSOR_THEME = mySystem.cursor.name;
    HYPRCURSOR_SIZE = toString mySystem.cursor.size;
  };

  # Home Manager version - should match your NixOS version
  home.stateVersion = "25.05";

  xdg.desktopEntries."PrusaSlicer" = {
    name = "PrusaSlicer";
    genericName = "3D Printing Software";
    # The --single-instance flag is the key here
    exec = "env DESKTOP_PORTAL_ID=PrusaSlicer prusa-slicer --single-instance %U";
    icon = "PrusaSlicer";
    terminal = false;
    categories = [
      "Graphics"
      "3DGraphics"
      "Engineering"
    ];
    mimeType = [
      "model/stl"
      "model/3mf"
      "x-scheme-handler/prusaslicer"
    ];
    settings = {
      StartupWMClass = "prusa-slicer";
    };
  };
  # XDG MIME type associations
  # The prusaslicer handler is provided by the PrusaSlicer package's own desktop
  # entry (mimeinfo.cache maps x-scheme-handler/prusaslicer=PrusaSlicer.desktop).
  # The previous entry pointed at org.kde.klipper.desktop, which does not exist
  # in nixpkgs and left a dangling association.
  xdg.mimeApps.defaultApplications = {
    "x-scheme-handler/prusaslicer" = [ "PrusaSlicer.desktop" ];
  };

  home.preferXdgDirectories = true;

  programs.direnv = {
    enable = true;
    nix-direnv.enable = true;
    silent = true;
  };

  programs.zsh = {
    enable = true;
    enableCompletion = true;
    autosuggestion.enable = true;
    syntaxHighlighting.enable = true;

    # No manual `eval "$(direnv hook zsh)"` here: programs.direnv.enable already
    # writes that hook into .zshrc, and the duplicate ran it twice per shell.

    shellAliases = {
      cdfh = "cd ~/Development/nix-dev/nix-config";

      # $HOST, not $HOSTNAME: zsh sets $HOST and leaves $HOSTNAME empty, so the
      # old form expanded to a bare `.#` and only worked because the flake
      # attribute happened to match the system hostname.
      #
      # Absolute path, not `.`: the alias now works from any directory.
      nix-flake-test = "sudo nixos-rebuild test      --flake /home/sithy/Development/nix-dev/nix-config#$HOST";
      nix-flake-switch = "sudo nixos-rebuild switch    --flake /home/sithy/Development/nix-dev/nix-config#$HOST";
      nix-flake-dry = "nixos-rebuild dry-build       --flake /home/sithy/Development/nix-dev/nix-config#$HOST";
    };

    oh-my-zsh = {
      enable = true;
      theme = "linuxonly"; # Set the Oh My Zsh theme to 'linuxonly'
      plugins = [
        "git"
        "sudo"
        "direnv"
      ]; # List of Oh My Zsh plugins to enable
    };
  };
}
