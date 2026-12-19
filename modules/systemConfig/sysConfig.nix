# Basic system configuration module
# Contains fundamental system settings like bootloader, time zone, and locale
{
  config,
  pkgs,
  lib,
  ...
}:

{
  # Bootloader configuration
  boot.loader.systemd-boot.enable = true; # Use systemd-boot as the bootloader
  boot.loader.efi.canTouchEfiVariables = true; # Allow modification of EFI variables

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
