# Inclusion is gated in users/<user>/home.nix by
# mySystem.packages.development.godot, so this module installs unconditionally
# rather than re-reading a second option for the same feature.
{ pkgs-unstable, ... }:

{
  home.packages = [
    pkgs-unstable.godot
  ];
}
