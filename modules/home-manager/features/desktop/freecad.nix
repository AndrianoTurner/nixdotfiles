{pkgs, ...}: {
  home.packages = [
    pkgs.freecad-appimage
    pkgs.freecad-mcp
  ];
}
