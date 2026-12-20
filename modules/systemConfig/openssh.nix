{ config, lib, ... }:

# OpenSSH server. Gated on mySystem.services.openssh so it is opt-in per host
# rather than global; the server profile turns it on by default.
#
# PasswordAuthentication defaults to false. A host that is not yet reachable by
# key sets mySystem.services.opensshPasswordAuthentication = true, which is the
# only supported way to relax it — editing the setting here would relax it for
# every host that enables SSH.

{
  config = lib.mkIf config.mySystem.services.openssh {
    services.openssh = {
      enable = true;
      settings = {
        PasswordAuthentication = config.mySystem.services.opensshPasswordAuthentication;
        # KbdInteractive stays off even with password auth on: it is a second
        # password path that PAM can answer, and nothing here needs it.
        KbdInteractiveAuthentication = false;
        PermitRootLogin = "no";
      };
    };
  };
}
