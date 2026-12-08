{
  config,
  pkgs,
  lib,
  ...
}: {
  programs.niri = {
    package = pkgs.niri;
    settings =
      import ./settings.nix {
        inherit pkgs lib;
        colors = config.lib.stylix.colors.withHashtag;
        inherit (config.home) pointerCursor;
      }
      // import ./keybinds.nix
      // import ./windowrules.nix;
  };

  home.packages = with pkgs; [
    brightnessctl
    wireplumber
    kdePackages.kio-extras
    playerctl
  ];
}
