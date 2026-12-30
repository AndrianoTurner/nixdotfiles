let
  kdeConnect = {
    from = 1714;
    to = 1764;
  };
in {
  networking.firewall = {
    enable = true;
    allowedTCPPortRanges = [kdeConnect];
    allowedUDPPortRanges = [kdeConnect];
    # Throne accepts proxy traffic from containers on Docker's default bridge
    # only; its own loopback use stays allowed.
    interfaces.docker0.allowedTCPPorts = [2080];
  };
}
