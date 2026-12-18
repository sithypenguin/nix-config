# tio, from unstable nixpkgs.
#
# A serial console client: it attaches a terminal to a serial adapter
# (/dev/ttyUSB0, /dev/ttyACM0) and speaks to whatever is on the other end — a
# switch console, a router, an embedded board. No display, so it lives in the
# base layer next to the other shell tools; a headless server reached over SSH
# is where it is most useful, which is why the peripheral it drives does not
# push it into gui/.
#
# Sourced from pkgs-unstable rather than the pinned stable set for the same
# reason as opencode: upstream ships often and the stable channel lags.
{ pkgs-unstable, ... }:

{
  home.packages = [
    pkgs-unstable.tio
  ];
}
