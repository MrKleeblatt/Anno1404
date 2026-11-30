# Gemeinsame, formatunabhängige Teile: Starter, Registry-Datei (UTF-16LE),
# Desktop-Eintrag, Setup-Antwortdatei und Prüfsummen der Spieldateien.
# Enthält keine Spieldaten; das Icon entsteht erst beim Einlesen der DVD.
{ lib, stdenvNoCC, glibc, version }:

stdenvNoCC.mkDerivation {
  pname = "anno1404-common";
  inherit version;
  src = ../launcher;
  nativeBuildInputs = [ glibc.bin ]; # iconv

  dontConfigure = true;
  dontBuild = true;
  dontPatchShebangs = true; # bleibt "#!/usr/bin/env bash" – portabel für AppImage/Debian

  installPhase = ''
    runHook preInstall

    install -Dm755 anno1404 $out/bin/anno1404
    install -Dm644 anno1404.desktop $out/share/applications/anno1404.desktop
    install -Dm644 setup.iss $out/share/anno1404/setup.iss
    install -Dm644 anno1404-files.sha256 $out/share/anno1404/anno1404-files.sha256

    # regedit erwartet UTF-16LE mit BOM und CRLF
    { printf '\xff\xfe'; sed 's/$/\r/' anno1404.reg | iconv -f UTF-8 -t UTF-16LE; } \
      > $out/share/anno1404/anno1404.reg

    runHook postInstall
  '';

  meta = {
    description = "Starter und Metadaten für ANNO 1404 – Königsedition (ohne Spieldaten)";
    license = lib.licenses.mit;
    platforms = [ "x86_64-linux" ];
  };
}
