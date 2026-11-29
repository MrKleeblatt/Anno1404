# Portables Wine (Kron4ek/Wine-Builds, wow64) für AppImage und Debian-Paket.
# Bewusst ohne Nix-Fixup: Die Binaries müssen die Bibliotheken des Zielsystems
# nutzen und dürfen nicht auf /nix/store verweisen.
{ lib, stdenvNoCC, fetchurl }:

stdenvNoCC.mkDerivation rec {
  pname = "wine-portable";
  version = "11.0";

  src = fetchurl {
    url = "https://github.com/Kron4ek/Wine-Builds/releases/download/${version}/wine-${version}-amd64-wow64.tar.xz";
    hash = "sha256-OVdO+hEyw8oNXHfdLt2+SknMoNbMLCkP9JJEk6HEAxQ=";
  };

  dontConfigure = true;
  dontBuild = true;
  dontFixup = true;

  installPhase = ''
    mkdir -p $out
    cp -a . $out/
  '';

  meta = {
    description = "Portables Wine ${version} (wow64, keine 32-Bit-Hostbibliotheken nötig)";
    homepage = "https://github.com/Kron4ek/Wine-Builds";
    license = lib.licenses.lgpl21Plus;
    platforms = [ "x86_64-linux" ];
  };
}
