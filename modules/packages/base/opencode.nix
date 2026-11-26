# OpenCode, from unstable nixpkgs.
#
# A terminal AI coding agent. It lives in the base layer rather than
# development/ because it is useful on every host, including a headless one
# reached over SSH — it needs no display, unlike godot.
#
# Sourced from pkgs-unstable rather than the pinned stable set so it tracks the
# upstream releases the project actually ships; the stable channel lags badly
# for tools that move this fast.
{ pkgs-unstable, ... }:

{
  home.packages = [
    pkgs-unstable.opencode
  ];
}
