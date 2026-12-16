{
  lib,
  stdenv,
  autoPatchelfHook,
  cups,
  dbus,
  zlib,
}:
stdenv.mkDerivation {
  pname = "kyocera-ecosys-m3655idn";
  version = "10.0";

  src = ./.;

  nativeBuildInputs = [
    autoPatchelfHook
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
    # Keep the filter name relative so queue PPDs copied by CUPS resolve it via
    # ServerBin instead of pinning a store path that GC removes after updates.
    # Drop the vendor prefilter: it is not shipped and only warns when missing.
    sed -i \
      -e '/^\*cupsPreFilter:/d' \
      -e 's|/usr/lib/cups/filter/kyofilter_X|kyofilter_X|' \
      Kyocera_ECOSYS_M3655idn.ppd
    install -Dm644 Kyocera_ECOSYS_M3655idn.ppd \
      $out/share/cups/model/Kyocera/Kyocera_ECOSYS_M3655idn.ppd
    install -Dm755 kyofilter_X $out/lib/cups/filter/kyofilter_X
    runHook postInstall
  '';

  meta = {
    description = "CUPS PPD and filter for the Kyocera ECOSYS M3655idn (vendor Linux package 10.0)";
    homepage = "https://www.kyoceradocumentsolutions.com/";
    license = lib.licenses.unfree;
    sourceProvenance = [lib.sourceTypes.binaryNativeCode];
    platforms = ["x86_64-linux"];
  };
}
