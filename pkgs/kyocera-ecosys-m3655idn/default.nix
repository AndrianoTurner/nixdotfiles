{
  lib,
  stdenv,
  autoPatchelfHook,
  cups,
  dbus,
  zlib,
  patchPpdFilesHook,
}:
stdenv.mkDerivation {
  pname = "kyocera-ecosys-m3655idn";
  version = "10.0";

  src = ./.;

  nativeBuildInputs = [
    autoPatchelfHook
    patchPpdFilesHook
  ];

  buildInputs = [
    cups.lib
    dbus
    zlib
  ];

  dontConfigure = true;
  dontBuild = true;

  installPhase = ''
    runHook preInstall
    install -Dm644 Kyocera_ECOSYS_M3655idn.ppd \
      $out/share/cups/model/Kyocera/Kyocera_ECOSYS_M3655idn.ppd
    install -Dm755 kyofilter_X $out/lib/cups/filter/kyofilter_X
    runHook postInstall
  '';

  # The vendor PPD calls /usr/lib/cups/filter/kyofilter_X; rewrite it to the store path.
  ppdFileCommands = ["kyofilter_X"];

  meta = {
    description = "CUPS PPD and filter for the Kyocera ECOSYS M3655idn (vendor Linux package 10.0)";
    homepage = "https://www.kyoceradocumentsolutions.com/";
    license = lib.licenses.unfree;
    sourceProvenance = [lib.sourceTypes.binaryNativeCode];
    platforms = ["x86_64-linux"];
  };
}
