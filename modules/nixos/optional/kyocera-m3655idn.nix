{pkgs, ...}: {
  services.printing = {
    enable = true;
    drivers = [pkgs.kyocera-ecosys-m3655idn];
  };

  hardware.sane = {
    enable = true;
    extraBackends = [pkgs.sane-airscan];
  };

  # Device addresses are set per queue/scan at runtime; discovery needs mDNS.
  services.avahi = {
    enable = true;
    nssmdns4 = true;
  };

  environment.systemPackages = [
    pkgs.simple-scan
    pkgs.system-config-printer
  ];
}
