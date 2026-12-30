{
  config,
  inputs,
  pkgs,
  repoRoot,
  ...
}: let
  user = "${repoRoot}/modules/home-manager/users/andriano";
in {
  imports = [
    inputs.sops-nix.homeManagerModules.sops
    inputs.stylix.homeModules.stylix
    "${repoRoot}/modules/home-manager/features/cli"
    "${user}/sops.nix"
    "${user}/git.nix"
    "${user}/pi"
    "${user}/ssh.nix"
  ];

  stylix = {
    enable = true;
    autoEnable = false;
    polarity = "dark";
    base16Scheme = "${inputs.stylix.inputs.tinted-schemes}/base16/rose-pine.yaml";
    targets.bat.enable = true;
    targets.yazi.enable = true;
  };

  systemd.user.services.throne = {
    Unit.Description = "Headless Throne";
    Service = {
      ExecStart = "${pkgs.throne}/bin/Throne --headless --data-dir %h/.config/Throne --api-listen 127.0.0.1:9095";
      Restart = "on-failure";
    };
    Install.WantedBy = ["default.target"];
  };

  programs.nh.enable = true;
  home = {
    stateVersion = "26.11";
    sessionPath = ["$HOME/.local/bin"];
    sessionVariables.JAVA_HOME = "${pkgs.jdk21}/lib/openjdk";
    sessionVariables.THRONE_KEY_FILE = "${config.home.homeDirectory}/.config/Throne/config/api.key";
    packages = with pkgs; [docker-compose vault-bin ouch thronectl];
  };
}
