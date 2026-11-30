# AppImage (Typ 2): portables Wine + Spieldaten in einem SquashFS hinter der
# statischen AppImage-Runtime. Läuft auf Debian & Co. direkt, auf NixOS über
# `appimage-run`.
#
# Layout im Image:
#   AppRun, anno1404.desktop, anno1404.png, .DirIcon, anno1404.reg
#   dxvk/x32/                   (DXVK, wird bei Bedarf ins Prefix kopiert)
#   usr/bin/anno1404            (gemeinsamer Starter)
#   usr/lib/anno1404/wine/      (portables Wine)
#   game/, redist/              (direkt aus dem Payload im Store)
{ lib, stdenvNoCC, fetchurl, writeText, squashfsTools
, common, payload, portableWine, dxvk, version }:

let
  runtime = fetchurl {
    url = "https://github.com/AppImage/type2-runtime/releases/download/20251108/runtime-x86_64";
    hash = "sha256-L8qLRDySUQ8Ug6iD9gBhrQm0a5eLJjHIB82HOkfsJg0=";
  };

  appRun = writeText "AppRun" ''
    #!/bin/sh
    HERE="$(dirname "$(readlink -f "$0")")"
    export ANNO1404_DATA="$HERE"
    export ANNO1404_WINE_BIN="''${ANNO1404_WINE_BIN:-$HERE/usr/lib/anno1404/wine/bin}"
    exec "$HERE/usr/bin/anno1404" "$@"
  '';
in
stdenvNoCC.mkDerivation {
  name = "ANNO_1404_Koenigsedition-${version}-x86_64.AppImage";
  dontUnpack = true;
  nativeBuildInputs = [ squashfsTools ];

  buildPhase = ''
    runHook preBuild

    mkdir -p appdir/usr/bin appdir/usr/lib/anno1404
    cp ${common}/bin/anno1404 appdir/usr/bin/anno1404
    cp -a ${portableWine} appdir/usr/lib/anno1404/wine
    cp ${common}/share/anno1404/anno1404.reg appdir/anno1404.reg
    cp -r ${dxvk} appdir/dxvk
    cp ${common}/share/applications/anno1404.desktop appdir/anno1404.desktop
    cp ${common}/share/icons/hicolor/256x256/apps/anno1404.png appdir/anno1404.png
    ln -s anno1404.png appdir/.DirIcon

    cp ${appRun} appdir/AppRun
    chmod -R u+w,go-w,a+rX appdir
    chmod 755 appdir/AppRun appdir/usr/bin/anno1404

    runHook postBuild
  '';

  # SquashFS direkt hinter die Runtime schreiben (spart eine Kopie von ~3 GB).
  installPhase = ''
    runHook preInstall

    offset=$(stat -c %s ${runtime})
    mksquashfs appdir/AppRun appdir/anno1404.desktop appdir/anno1404.png \
      appdir/.DirIcon appdir/anno1404.reg appdir/dxvk appdir/usr \
      ${payload}/game ${payload}/redist \
      $out -offset "$offset" -noappend \
      -comp zstd -Xcompression-level 9 -b 1M \
      -all-root -root-mode 0755 \
      -processors "$NIX_BUILD_CORES" -no-progress
    dd if=${runtime} of=$out conv=notrunc status=none
    chmod 755 $out

    runHook postInstall
  '';

  dontFixup = true;

  meta = {
    description = "ANNO 1404 – Königsedition als AppImage (private Paketierung)";
    license = lib.licenses.unfree;
    platforms = [ "x86_64-linux" ];
  };
}
