# Basic system configuration module
# Contains fundamental system settings like bootloader, time zone, and locale
{
  config,
  pkgs,
  lib,
  ...
}:

{
  # Bootloader configuration.
  #
  # Gated on extlinux being off: an SD-image host (aarch64 boards) selects
  # boot.loader.generic-extlinux-compatible, and both loaders define
  # system.build.installBootLoader, which is a unique option. Enabling both
  # fails evaluation with "defined multiple times while it's expected to be
  # unique". EFI variable writes are meaningless on a board with no EFI, so
  # they follow the same gate.
  boot.loader.systemd-boot.enable = !config.boot.loader.generic-extlinux-compatible.enable;
  boot.loader.efi.canTouchEfiVariables = !config.boot.loader.generic-extlinux-compatible.enable;

  # Nix package manager settings
  nix.settings.experimental-features = [
    "nix-command"
    "flakes"
  ]; # Enable flakes and new CLI

  # System locale and timezone
  time.timeZone = "America/New_York"; # System timezone
  i18n.defaultLocale = "en_US.UTF-8"; # Default system locale

  # No i18n.extraLocaleSettings: every entry restated defaultLocale, and NixOS
  # derives each LC_* role from defaultLocale when the attrset is unset.

  # Package configuration
  nixpkgs.config.allowUnfree = true; # Allow installation of unfree packages

  # Garbage collection. Without this the store grows without bound and /boot
  # can fill up with old generations.
  #
  #   weekly + 14d  keeps at least one prior generation as a rollback target,
  #                 which --delete-old would not.
  #   persistent    catches up after downtime, so a machine that is asleep at
  #                 the timer's slot still collects.
  nix.gc = {
    automatic = true;
    dates = "weekly";
    options = "--delete-older-than 14d";
    persistent = true;
  };

  # Hard-link identical store paths, so repeated builds stop multiplying
  # copies of the same files.
  nix.settings.auto-optimise-store = true;

  # nixos-raspberrypi publishes the rpi4 vendor kernel to a public binary
  # cache. Without it the kernel has to compile under qemu-user, which is hours
  # of wall clock for one SD image.
  #
  # trusted-users is part of the same change, not an unrelated convenience:
  # `substituters` and `trusted-public-keys` are restricted settings, so a
  # non-root user's build silently ignores the cache with
  # "ignoring untrusted substituter ... you are not a trusted user" and falls
  # back to compiling. @wheel is the smallest group that covers the interactive
  # account on every host here.
  nix.settings = {
    substituters = [ "https://nixos-raspberrypi.cachix.org" ];
    trusted-substituters = [ "https://nixos-raspberrypi.cachix.org" ];
    trusted-public-keys = [ "nixos-raspberrypi.cachix.org-1:4iMO9LXa8BqhU+Rpg6LQKiGa2lsNh/j2oiYLNOQ5sPI=" ];
    trusted-users = [ "@wheel" ];
  };

  # openssl on every host, unconditionally: it is a system-level tool (cert
  # inspection, key derivation, `openssl s_client` against a switch's HTTPS UI),
  # not a per-host choice. nix-ld also lists it as a runtime library, but that
  # only satisfies dynamically linked binaries — it puts no `openssl` binary on
  # PATH, which is why the CLI is installed here.
  environment.systemPackages = [ pkgs.openssl ];

  # Printing support for network and USB printers.
  # Gated on mySystem.services.printing: a headless server should not run CUPS
  # or open mDNS ports just because it shares this module.
  services.printing = lib.mkIf config.mySystem.services.printing {
    enable = true;
    drivers = [ pkgs.gutenprint ];
  };
  services.ipp-usb.enable = lib.mkIf config.mySystem.services.printing true;
  services.avahi = lib.mkIf config.mySystem.services.printing {
    enable = true;
    nssmdns4 = true;
    openFirewall = true;
  };
}
