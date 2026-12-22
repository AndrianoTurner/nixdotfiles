{
  config,
  lib,
  ...
}: {
  sops.secrets = lib.genAttrs ["dev-runners" "remote-builders" "remote-cache"] (_: {
    mode = "0400";
    restartUnits = ["nix-daemon.service"];
  });

  nix = {
    distributedBuilds = true;
    settings = {
      max-jobs = lib.mkForce 0;
      builders-use-substitutes = true;
      builders = "@${config.sops.secrets.remote-builders.path}";
    };
    extraOptions = ''
      !include ${config.sops.secrets.remote-cache.path}
    '';
  };
}
