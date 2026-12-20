{ ... }:

# sithy-top — desktop. Role policy comes from modules/profiles/desktop.nix,
# selected in flake.nix. Only what is specific to THIS machine lives here.

{
  imports = [ ./hardware-configuration.nix ];

  mySystem = {
    hardware.gpu = "amd";

    services.ollama.enable = true;
    gaming.gamescope = true;

    # Logitech peripherals: Solaar for the receiver/mouse/keyboard, headsetcontrol
    # for the headset. Both options exist for every host; only this machine sets
    # them, so the laptop stays clean until it needs them.
    packages.gui.solaar = true;
    packages.gui.headsetcontrol = true;

    # tio drives the USB serial adapter on this machine. The option exists on
    # every host and defaults to off, so a future server costs one line.
    packages.base.tio = true;
    packages.base.lazyssh = true;

    # Podman is enabled for local container management via Podman Desktop.
    # services.podman.user defaults to mySystem.primaryUser, so it is not
    # repeated here.
    services.podman.enable = true;
  };

  networking.hostName = "sithy-top";

  # aarch64 emulation, so this machine can build the nix-pi-dev SD image
  # locally instead of needing an aarch64 builder. Registers a binfmt_misc
  # handler and adds aarch64-linux to nix.settings.extra-platforms, which is
  # what lets `nix build .#nixosConfigurations.nix-pi-dev...` run here.
  boot.binfmt.emulatedSystems = [ "aarch64-linux" ];
}
