{ lib, nixos-raspberrypi, ... }:

# nix-pi-dev — Raspberry Pi 4B.
#
# No `nixos-generate-config` output applies here: the Pi has no PCIe bus to
# enumerate and no EFI variables. The generic aarch64 SD-image module supplies
# the partition layout (/boot/firmware FAT + ext4 root that grows on first
# boot), and nixos-hardware's raspberry-pi/4 profile supplies the vendor kernel,
# device-tree filter and initrd modules.

{
  imports = [
    # nixos-raspberrypi's sd-image module: pairs the generic sd-image builder
    # with boot.loader.raspberry-pi (U-Boot chainload, 1024 MiB firmware
    # partition). nixpkgs' sd-image-aarch64 cannot be used here — it sets
    # generic-extlinux-compatible directly and knows nothing about
    # boot.loader.raspberry-pi.
    nixos-raspberrypi.nixosModules.sd-image
  ];

  # The vendor kernel comes from nixos-raspberrypi's overlays; nixpkgs 26.11
  # removed the linux-rpi series outright.
  hardware.enableRedistributableFirmware = lib.mkDefault true;

  # Target platform, in the same place the other hosts declare it. Without it
  # nixpkgs.hostPlatform is undefined and every read of it fails with
  # "was accessed but has no value defined" — mkHost's `system` argument only
  # reaches the deprecated nixpkgs.system option.
  nixpkgs.hostPlatform = lib.mkDefault "aarch64-linux";

  # The SD-image module imports nixpkgs' profiles/base.nix, which pulls in ZFS
  # support and leaves forceImportRoot at its old default of true. 26.11 warns
  # about it on every evaluation; this board has no ZFS pool, so state it.
  boot.zfs.forceImportRoot = false;
}
