{
  inputs,
  lib,
  pkgs,
  ...
}: let
  cursorTheme = "Bibata-Modern-Classic";
  cursorSize = 24;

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
    packages = with pkgs; [
      bibata-cursors
      libreoffice-stable
    ];
    sessionVariables = {
      XCURSOR_THEME = cursorTheme;
      XCURSOR_SIZE = toString cursorSize;
    };
    pointerCursor = {
      enable = true;
      package = pkgs.bibata-cursors;
      name = cursorTheme;
      size = cursorSize;
      gtk.enable = true;
      x11.enable = true;
    };
  };
}
