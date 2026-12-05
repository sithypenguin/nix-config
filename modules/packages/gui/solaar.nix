# Solaar — Logitech Unifying/Bolt receiver and device manager.
#
# GUI + tray app, so it lives in the gui category: a headless host has no
# session for it to attach to. The udev rules that let it reach /dev/hidraw*
# as the seated user are installed by modules/systemConfig/logitech.nix,
# gated on the same option.
{ pkgs, ... }:
{
  home.packages = [ pkgs.solaar ];
}
