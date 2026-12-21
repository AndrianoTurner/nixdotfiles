{
  appimageTools,
  fetchurl,
}: let
  pname = "meitou-launcher";
  version = "1.29.0";
  src = fetchurl {
    url = "https://github.com/VlcekM/MeitouClient/releases/download/launcher-v${version}/MeitouLauncher-linux-x64.AppImage";
    hash = "sha256-1Km8rmONqyiS31YKV1nyHmxzxosBhVqtdxpc7WfI9Vg=";
  };
  contents = appimageTools.extract {inherit pname version src;};
in
  appimageTools.wrapType2 {
    inherit pname version src;
    extraPkgs = pkgs: [pkgs.icu];
    extraInstallCommands = ''
      install -Dm644 ${contents}/MeitouLauncher.desktop -t $out/share/applications
      install -Dm644 ${contents}/MeitouLauncher.png -t $out/share/icons/hicolor/64x64/apps
    '';
    meta.platforms = ["x86_64-linux"];
  }
