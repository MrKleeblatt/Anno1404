# Natives Nix-Paket: Wine aus nixpkgs, Spieldaten per Symlink aus dem Store.
{ lib, stdenvNoCC, makeWrapper, bash, coreutils, gnutar, gzip, glibc
, wine, common, payload, version }:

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

    ln -s ${payload}/game   $out/share/anno1404/game
    ln -s ${payload}/redist $out/share/anno1404/redist
    ln -s ${common}/share/anno1404/anno1404.reg $out/share/anno1404/anno1404.reg
    cp -r ${common}/share/applications ${common}/share/icons $out/share/

    wrapProgram $out/bin/anno1404 \
      --set ANNO1404_DATA $out/share/anno1404 \
      --set-default ANNO1404_WINE_BIN ${wine}/bin \
      --prefix PATH : ${lib.makeBinPath [ coreutils gnutar gzip glibc.bin ]}

    runHook postInstall
  '';

  meta = {
    description = "ANNO 1404 – Königsedition (Wine, private Paketierung)";
    license = lib.licenses.unfree;
    platforms = [ "x86_64-linux" ];
    mainProgram = "anno1404";
  };
}
