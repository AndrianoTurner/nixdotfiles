{
  networking.firewall = {
    enable = true;
    # Throne accepts proxy traffic from containers on Docker's default bridge
    # only; its own loopback use stays allowed.
    interfaces.docker0.allowedTCPPorts = [2080];
  };
}
