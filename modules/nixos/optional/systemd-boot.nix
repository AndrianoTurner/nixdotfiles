{
  boot.loader = {
    systemd-boot = {
      enable = true;
      configurationLimit = 8;
      consoleMode = "max";
    };
    efi.canTouchEfiVariables = true;
  };
}
