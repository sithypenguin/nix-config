# Hermes Agent CLI, from the upstream flake.
#
# This is the same package the desktop client is built from and the same
# commit the gateway runs, so the CLI and the gateway cannot drift. It lands
# in the Home Manager profile at /etc/profiles/per-user/<user>/bin, which is
# already on PATH in a login, interactive and Plasma-launched shell — no
# sessionPath entry is needed.
#
# The package is passed in through extraSpecialArgs as `hermesAgentCli` so
# this module does not need to know the flake input's attribute path.
{ hermesAgentCli, ... }:

{
  home.packages = [ hermesAgentCli ];
}
