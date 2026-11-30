# DXVK (Direct3D 8–11 über Vulkan), offizielle Release-Builds. Nur die
# 32-Bit-DLLs: ANNO 1404 und seine Hilfsprogramme sind 32-Bit-Programme.
{ lib, stdenvNoCC, fetchurl }:

stdenvNoCC.mkDerivation rec {
  pname = "dxvk";
  version = "3.1.1";

  src = fetchurl {
    url = "https://github.com/doitsujin/dxvk/releases/download/v${version}/dxvk-${version}.tar.gz";
    hash = "sha256-QFZbSnJKrcRDP6TgELSyORbZsfG67uZOFxhtuU9U5gg=";
  };

  dontConfigure = true;
  dontBuild = true;
  dontFixup = true;

  installPhase = ''
    mkdir -p $out/x32
    cp x32/*.dll $out/x32/
  '';

  meta = {
    description = "DXVK ${version} (32-Bit-DLLs)";
    homepage = "https://github.com/doitsujin/dxvk";
    license = lib.licenses.zlib;
    platforms = [ "x86_64-linux" ];
  };
}
