# headsetcontrol — CLI control for USB headsets (Logitech, Corsair,
# SteelSeries, HyperX, …): sidetone, battery, LED, chatmix.
#
# A terminal tool, but it stays in the gui category: a headset is something you
# wear at a machine you are sitting at, so there is no case for carrying it on a
# headless host. Its udev rules come from modules/systemConfig/logitech.nix.
{ pkgs, ... }:
{
  home.packages = [ pkgs.headsetcontrol ];
}
