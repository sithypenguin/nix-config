{
  config,
  lib,
  pkgs,
  ...
}:

# First-boot provisioning from a secrets file on the firmware partition.
#
# The account password and the WiFi PSK must not live in this repo, in the Nix
# store, or in the image. They are written to the FAT firmware partition after
# flashing — any OS can mount that partition — read once on first boot, applied,
# and shredded.
#
# This is deliberately not users.users.<name>.hashedPasswordFile: that option is
# read on every activation, so the file would have to stay on the card forever
# and the next rebuild would warn once it was gone. `chpasswd` plus the default
# users.mutableUsers = true sets the password once and leaves it in /etc/shadow,
# which is what a mutable account expects.

let
  cfg = config.mySystem.services.firstBootProvision;
  nmcli = "${config.networking.networkmanager.package}/bin/nmcli";
in
{
  config = lib.mkIf cfg.enable {
    systemd.services.nix-pi-provision = {
      description = "Apply account password and WiFi credentials from the firmware partition";
      wantedBy = [ "multi-user.target" ];
      wants = [ "NetworkManager.service" ];
      after = [ "NetworkManager.service" ];
      path = [
        pkgs.coreutils
        pkgs.shadow
        pkgs.util-linux
      ];
      serviceConfig = {
        Type = "oneshot";
        RemainAfterExit = true;
      };
      script = ''
        set -eu

        stamp=${lib.escapeShellArg cfg.stampFile}
        secrets=${lib.escapeShellArg cfg.secretsFile}
        dev=${lib.escapeShellArg cfg.firmwareDevice}
        mnt=${lib.escapeShellArg cfg.mountPoint}

        if [ -e "$stamp" ]; then
          echo "nix-pi-provision: already provisioned ($stamp exists), nothing to do"
          exit 0
        fi

        mounted=0
        if ! mountpoint -q "$mnt"; then
          mkdir -p "$mnt"
          mount "$dev" "$mnt"
          mounted=1
        fi

        if [ ! -f "$secrets" ]; then
          echo "nix-pi-provision: $secrets not found; skipping. SSH key auth still works." >&2
          if [ "$mounted" = 1 ]; then umount "$mnt"; fi
          exit 0
        fi

        # Strip CR so a file written on Windows still parses.
        tmp=$(mktemp)
        tr -d '\r' < "$secrets" > "$tmp"
        set -a
        . "$tmp"
        set +a
        rm -f "$tmp"

        if [ -n "''${NIX_PI_USER_PASSWORD:-}" ]; then
          printf '%s:%s\n' ${lib.escapeShellArg cfg.user} "$NIX_PI_USER_PASSWORD" | chpasswd
          echo "nix-pi-provision: password set for ${cfg.user}"
        else
          echo "nix-pi-provision: NIX_PI_USER_PASSWORD unset; password unchanged" >&2
        fi

        if [ -n "''${NIX_PI_WIFI_SSID:-}" ] && [ -n "''${NIX_PI_WIFI_PSK:-}" ]; then
          ${nmcli} --wait 30 device wifi connect "$NIX_PI_WIFI_SSID" password "$NIX_PI_WIFI_PSK" \
            || echo "nix-pi-provision: wifi connect failed; retry with nmcli device wifi connect" >&2
        else
          echo "nix-pi-provision: NIX_PI_WIFI_SSID/PSK unset; wifi not configured" >&2
        fi

        shred -u "$secrets" 2>/dev/null || rm -f "$secrets"
        if [ "$mounted" = 1 ]; then umount "$mnt"; fi
        touch "$stamp"
        echo "nix-pi-provision: done"
      '';
    };
  };
}
