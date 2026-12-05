# headsetcontrol — CLI control for USB headsets (Logitech, Corsair,
# SteelSeries, HyperX, …): sidetone, battery, LED, chatmix.
#
# A terminal tool with no display requirement, so it sits in the base layer
# rather than gui: a headless host can carry it and drive a headset over SSH.
# Its udev rules come from modules/systemConfig/logitech.nix.
{ pkgs, ... }:
{
  home.packages = [ pkgs.headsetcontrol ];
}
