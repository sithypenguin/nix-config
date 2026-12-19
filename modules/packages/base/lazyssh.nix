# lazyssh — terminal SSH manager.
#
# A TUI over ~/.ssh/config: pick a host, connect. No display, so it lives in
# the base layer beside the other shell tools; a headless host reached over SSH
# is exactly where a host picker is useful.
#
# Taken from the pinned stable set, not pkgs-unstable: both inputs currently
# carry 0.3.0, so "from unstable" would buy no version and one more argument.
{ pkgs, ... }:

{
  home.packages = [
    pkgs.lazyssh
  ];
}
