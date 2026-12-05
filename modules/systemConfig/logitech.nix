# udev rules for the Logitech peripherals.
#
# The packages themselves are installed per user by users/<user>/home.nix, but
# raw hidraw access is a system concern: without these rules Solaar and
# headsetcontrol can only see /dev/hidraw* as root, which makes them look
# installed-but-broken. Each rule set is gated on the same option that installs
# its package, so a host that turns a package off carries no dangling rule.
#
# logitech-udev-rules is Solaar's own rule file split into a standalone
# derivation, so the system closure gets the rules without a second Qt/Python
# copy of Solaar.
{
  config,
  lib,
  pkgs,
  ...
}:

{
  config =
    lib.mkIf (config.mySystem.packages.gui.solaar || config.mySystem.packages.base.headsetcontrol)
      {
        services.udev.packages =
          lib.optionals config.mySystem.packages.gui.solaar [ pkgs.logitech-udev-rules ]
          ++ lib.optionals config.mySystem.packages.base.headsetcontrol [ pkgs.headsetcontrol ];
      };
}
