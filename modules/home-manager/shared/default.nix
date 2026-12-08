{
  inputs,
  lib,
  pkgs,
  ...
}: let
  cursor = import ../../desktop-cursor.nix {inherit pkgs;};

  mergedWallpapers = pkgs.symlinkJoin {
    name = "merged-wallpapers";
    paths = [
      ./wallpapers
      "${inputs.wallpaper-bank}/wallpapers"
    ];
  };
in {
  nix = {
    package = lib.mkDefault pkgs.nix;
    settings = {
      experimental-features = [
        "nix-command"
        "flakes"
        "ca-derivations"
      ];
      warn-dirty = false;
    };
  };

  programs = {
    home-manager.enable = true;
    git.enable = true;
    nh.enable = true;
  };

  xdg.configFile = {
    "face".source = ./face;
    "wallpapers".source = mergedWallpapers;
  };

  home = {
    stateVersion = lib.mkDefault "22.05";
    sessionPath = ["$HOME/.local/bin"];
    packages = [pkgs.libreoffice-stable];
    pointerCursor = {
      enable = true;
      inherit (cursor) package name size;
      gtk.enable = true;
      x11.enable = true;
    };
  };
}
