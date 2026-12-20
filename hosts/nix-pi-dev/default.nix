{ lib, ... }:

# nix-pi-dev — Raspberry Pi 4B, headless. Role policy comes from
# modules/profiles/server.nix, selected in flake.nix.
#
# Build the card image with:
#   nix build .#nixosConfigurations.nix-pi-dev.config.system.build.sdImage

{
  imports = [
    ./hardware-configuration.nix
    # PoE HAT fan curve. Imported here rather than from modules/ because it
    # defines hardware.raspberry-pi.configtxt, which only exists on a host that
    # imports nixos-hardware's raspberry-pi profile. A shared module cannot
    # gate on that: mkIf still registers the definition, and reading `config`
    # or `options` inside `imports` is infinite recursion.
    ../../modules/systemConfig/raspberry-pi-poe-hat.nix
    # Reads the password and WiFi PSK from the firmware partition on first boot.
    ../../modules/systemConfig/first-boot-provision.nix
  ];

  mySystem = {
    # Temporary: password login stays available until the key path is proven on
    # the real board. Flip to false once key auth is confirmed working.
    services.opensshPasswordAuthentication = true;

    # Password and WiFi PSK come from /boot/firmware/nix-pi-secrets.env, which
    # is written to the card after flashing and shredded on first boot. Nothing
    # secret is in this repo or in the image.
    services.firstBootProvision.enable = true;
  };

  # Chainload U-Boot: the GPU firmware loads u-boot.bin, which then reads
  # extlinux.conf from the root partition. Without this the firmware partition
  # has no kernel= line and no u-boot.bin, so nothing boots.
  hardware.raspberry-pi.firmware.uboot.enable = true;

  networking.hostName = "nix-pi-dev";

  # eth0/wlan0 rather than end0/wlp1s0: the static addressing below names
  # interfaces, and a predictable-name change across kernel or systemd versions
  # would silently leave the wired link unaddressed.
  networking.usePredictableInterfaceNames = false;

  # Static wired address plus the route to the 10.90.0.0/24 homelab subnet.
  # NetworkManager owns the interface (the server profile enables it), so the
  # address lives in an NM profile rather than networking.interfaces, which the
  # scripted backend does not apply when NM is enabled.
  networking.networkmanager.ensureProfiles.profiles.wired-static = {
    connection = {
      id = "wired-static";
      type = "ethernet";
      interface-name = "eth0";
      autoconnect = true;
    };
    ipv4 = {
      method = "manual";
      address1 = "10.50.4.3/24,10.50.4.1";
      dns = "10.50.4.1;";
      route1 = "10.90.0.0/24,10.50.4.1";
    };
    ipv6.method = "disabled";
  };

  # Wireless stays DHCP: the Pi is expected to associate to the existing WLAN
  # and the wired link carries the stable address.
  networking.networkmanager.ensureProfiles.profiles.wlan-dhcp = {
    connection = {
      id = "wlan-dhcp";
      type = "wifi";
      interface-name = "wlan0";
      autoconnect = true;
    };
    wifi = {
      mode = "infrastructure";
    };
    ipv4.method = "auto";
  };

  # Key-only login for the account, with the generated nix-pi-dev key. The
  # public half is not a secret; it is committed so the image is reproducible.
  users.users.sithy.openssh.authorizedKeys.keys = [
    "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIDGeft6IvC5KVHJQ40uYz77CZxhOlzwOLPzHn0m6XL7o nix-pi-dev"
  ];
}
