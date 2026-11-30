# Natives Nix-Paket: Wine aus nixpkgs. Spieldaten werden beim ersten Start von
# der DVD eingelesen (siehe launcher/anno1404).
{ lib, stdenvNoCC, makeWrapper, bash, coreutils, diffutils, findutils, gnugrep
, gawk, util-linux, gnused, icoutils, gnutar, gzip, glibc, wine, common, dxvk, version }:

stdenvNoCC.mkDerivation {
  pname = "anno1404-koenigsedition";
  inherit version;
  dontUnpack = true;
  nativeBuildInputs = [ makeWrapper ];

  installPhase = ''
    runHook preInstall

    mkdir -p $out/bin $out/share/anno1404
    install -m755 ${common}/bin/anno1404 $out/bin/anno1404
    substituteInPlace $out/bin/anno1404 \
      --replace-fail '#!/usr/bin/env bash' '#!${bash}/bin/bash'

    ln -s ${dxvk} $out/share/anno1404/dxvk
    for f in anno1404.reg setup.iss anno1404-files.sha256; do
      ln -s ${common}/share/anno1404/$f $out/share/anno1404/$f
    done
    cp -r ${common}/share/applications $out/share/

    wrapProgram $out/bin/anno1404 \
      --set ANNO1404_DATA $out/share/anno1404 \
      --set ANNO1404_LAUNCHER $out/bin/anno1404 \
      --set-default ANNO1404_WINE_BIN ${wine}/bin \
      --prefix PATH : ${lib.makeBinPath [ coreutils diffutils findutils gnugrep gnused gawk util-linux icoutils gnutar gzip glibc.bin ]} \
      --suffix PATH : /run/current-system/sw/bin # udisksctl, zenity vom System

    runHook postInstall
  '';

  meta = {
    description = "ANNO 1404 – Königsedition unter Wine (ohne Spieldaten)";
    license = lib.licenses.mit;
    platforms = [ "x86_64-linux" ];
    mainProgram = "anno1404";
  };
}
