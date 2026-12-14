{
  appimageTools,
  fetchFromGitHub,
  fetchurl,
  freecad-mcp,
  runCommand,
}: let
  pname = "freecad";
  version = "26.3";

  src = fetchurl {
    url = "https://github.com/FreeCAD/FreeCAD/releases/download/${version}/FreeCAD_${version}-Linux-x86_64.AppImage";
    hash = "sha256-4gKAkbHkFoznX2L0nppmlJMveGWRGnEu/tE2julsObI=";
  };

  woodworking = fetchFromGitHub {
    owner = "dprojects";
    repo = "Woodworking";
    tag = "4.0";
    hash = "sha256-aIx86PjUiFuGeWl/q6CRhr211a6hTD6g+Ie7cRGxZig=";
  };

  # Bundle both addons in FreeCAD's own Mod directory.
  contents = appimageTools.extract {
    inherit pname version src;
    postExtract = ''
      cp -r ${freecad-mcp.addon} $out/usr/Mod/FreeCADMCP
      cp -r ${woodworking} $out/usr/Mod/Woodworking
    '';
  };

  wrapped = appimageTools.wrapAppImage {
    inherit pname version src contents;
  };
in
  runCommand "${pname}-${version}" {} ''
    mkdir -p $out/bin $out/share/applications $out/share/icons/hicolor/scalable/apps
    ln -s ${wrapped}/bin/freecad $out/bin/freecad
    sed 's|^Exec=.*|Exec=freecad %F|' ${contents}/org.freecad.FreeCAD.desktop \
      > $out/share/applications/org.freecad.FreeCAD.desktop
    ln -s ${contents}/org.freecad.FreeCAD.svg \
      $out/share/icons/hicolor/scalable/apps/org.freecad.FreeCAD.svg
  ''
