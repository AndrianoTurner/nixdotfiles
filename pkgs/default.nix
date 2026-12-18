# Custom packages, that can be defined similarly to ones from nixpkgs
# You can build them using 'nix build .#example'
pkgs: let
  freecad-mcp = pkgs.callPackage ./freecad-mcp {};
in {
  # example = pkgs.callPackage ./example { };
  freecad-appimage = pkgs.callPackage ./freecad-appimage {inherit freecad-mcp;};
  inherit freecad-mcp;
  gsd-pi = pkgs.callPackage ./gsd-pi {};
  ilspy = pkgs.callPackage ./ilspy {};
  meitou-launcher = pkgs.callPackage ./meitou-launcher {};
  pi-acp = pkgs.callPackage ./pi-acp {};
  agent-browser-bin = pkgs.callPackage ./agent-browser-bin {};
  mihomo-router = pkgs.callPackage ./mihomo-router {};
  kyocera-ecosys-m3655idn = pkgs.callPackage ./kyocera-ecosys-m3655idn {};
}
