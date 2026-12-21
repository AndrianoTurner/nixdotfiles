{
  repoRoot,
  pkgs,
  ...
}: {
  imports = ["${repoRoot}/modules/home-manager/users/andriano"];

  home.packages = [
    pkgs.meitou-launcher
    pkgs.vesktop
  ];
}
