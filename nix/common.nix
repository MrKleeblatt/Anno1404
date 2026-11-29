# Gemeinsame, formatunabhängige Teile: Starter, Registry-Datei (UTF-16LE),
# Desktop-Eintrag und aus Addon.exe extrahierte Icons.
{ lib, stdenvNoCC, icoutils, glibc, payload, version }:

stdenvNoCC.mkDerivation {
  pname = "anno1404-common";
  inherit version;
  src = ../launcher;
  nativeBuildInputs = [ icoutils glibc.bin ]; # glibc.bin für iconv

  dontConfigure = true;
  dontBuild = true;
  dontPatchShebangs = true; # bleibt "#!/usr/bin/env bash" – portabel für AppImage/Debian

  installPhase = ''
    runHook preInstall

    install -Dm755 anno1404 $out/bin/anno1404
    install -Dm644 anno1404.desktop $out/share/applications/anno1404.desktop

    # regedit erwartet UTF-16LE mit BOM und CRLF
    mkdir -p $out/share/anno1404
    { printf '\xff\xfe'; sed 's/$/\r/' anno1404.reg | iconv -f UTF-8 -t UTF-16LE; } \
      > $out/share/anno1404/anno1404.reg

    # Icons aus der Spiel-EXE
    wrestool -x -t14 ${payload}/game/Addon.exe > icon.ico
    icotool -x -o . icon.ico
    for png in icon_*.png; do
      size=$(echo "$png" | sed -E 's/^icon_[0-9]+_([0-9]+)x[0-9]+x[0-9]+\.png$/\1/')
      install -Dm644 "$png" "$out/share/icons/hicolor/''${size}x''${size}/apps/anno1404.png"
    done

    runHook postInstall
  '';

  meta = {
    description = "Gemeinsame Starter- und Metadaten für ANNO 1404 – Königsedition";
    license = lib.licenses.unfree;
    platforms = [ "x86_64-linux" ];
  };
}
