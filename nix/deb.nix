# Debian-Paket (amd64) mit portablem Wine unter /opt/anno1404. Enthält keine
# Spieldaten; die DVD wird beim ersten Start eingelesen.
{ lib, stdenvNoCC, writeText, gnutar, xz
, common, portableWine, dxvk, debVersion }:

let
  depends = lib.concatStringsSep ", " [
    "bash" "diffutils" "findutils" "util-linux" "icoutils" "hicolor-icon-theme"
    "libc6 (>= 2.31)"
    "libx11-6" "libxext6" "libxrender1" "libxrandr2" "libxi6" "libxcursor1"
    "libxcomposite1" "libxinerama1" "libxfixes3" "libxxf86vm1" "libxkbcommon0"
    "libfreetype6" "libfontconfig1"
    "libgl1" "libegl1"
    "libgnutls30t64 | libgnutls30"
    "libasound2t64 | libasound2"
    "libdbus-1-3"
  ];
  recommends = lib.concatStringsSep ", " [
    "udisks2" "zenity" "libgl1-mesa-dri" "libpulse0" "libvulkan1" "mesa-vulkan-drivers"
  ];

  # @INSTALLED@ wird beim Bauen durch die Größe in KiB ersetzt.
  control = writeText "control" ''
    Package: anno1404-koenigsedition
    Version: ${debVersion}
    Provides: anno1404
    Architecture: amd64
    Maintainer: Lokaler Build <root@localhost>
    Installed-Size: @INSTALLED@
    Depends: ${depends}
    Recommends: ${recommends}
    Section: non-free/games
    Priority: optional
    Description: ANNO 1404 - Königsedition unter Wine (ohne Spieldaten)
     ANNO 1404 inklusive Venedig-Addon, lauffähig über ein mitgeliefertes
     portables Wine 11.0 (wow64, keine i386-Multiarch nötig). Auf
     Grafikkarten mit guter Vulkan-Unterstützung wird automatisch DXVK genutzt.
     .
     Enthält keine Spieldaten: Beim ersten Start wird die eigene DVD (oder ein
     .iso-Abbild davon) einmalig eingelesen.
  '';

  readme = writeText "README.Debian" ''
    ANNO 1404 – Königsedition unter Wine (enthält keine Spieldaten)

    Start: "anno1404" oder über das Startmenü. Beim ersten Start wird
    die DVD bzw. ein .iso-Abbild eingelesen und ein Wine-Prefix angelegt;
    danach fragt das Spiel nach der Seriennummer (Online-Aktivierung).
    Hilfe: "anno1404 help".
  '';
in
stdenvNoCC.mkDerivation {
  # "~" ist in Nix-Store-Namen nicht erlaubt; die Version im Paket behält es
  name = "anno1404-koenigsedition_${lib.replaceStrings [ "~" ] [ "-" ] debVersion}_amd64.deb";
  dontUnpack = true;
  nativeBuildInputs = [ gnutar xz ];

  buildPhase = ''
    runHook preBuild

    r=root
    mkdir -p $r/opt/anno1404/bin $r/opt/anno1404/lib/anno1404 \
             $r/opt/anno1404/share/anno1404 $r/usr/games \
             $r/usr/share/applications $r/usr/share/doc/anno1404-koenigsedition
    cp ${common}/bin/anno1404 $r/opt/anno1404/bin/anno1404
    cp -a ${portableWine} $r/opt/anno1404/lib/anno1404/wine
    cp ${common}/share/anno1404/anno1404.reg ${common}/share/anno1404/setup.iss \
       ${common}/share/anno1404/anno1404-files.sha256 $r/opt/anno1404/share/anno1404/
    cp -r ${dxvk} $r/opt/anno1404/share/anno1404/dxvk
    ln -s ../../opt/anno1404/bin/anno1404 $r/usr/games/anno1404
    cp ${common}/share/applications/anno1404.desktop $r/usr/share/applications/
    cp ${readme} $r/usr/share/doc/anno1404-koenigsedition/README.Debian
    chmod -R u+w,go-w,a+rX $r

    installed=$(du -sk --apparent-size $r | cut -f1)

    mkdir control
    sed "s/@INSTALLED@/$installed/" ${control} > control/control
    tar -C control --format=gnu --owner=0 --group=0 --numeric-owner \
        --mtime=@0 -cJf control.tar.xz ./control

    runHook postBuild
  '';

  installPhase = ''
    runHook preInstall

    # ar-Mitgliedskopf: Name(16) mtime(12) uid(6) gid(6) mode(8) size(10) "`\n"
    arhdr() { printf '%-16s%-12s%-6s%-6s%-8s%-10s`\n' "$1" 0 0 0 100644 "$2"; }
    pad()   { if [ $(( $1 % 2 )) -eq 1 ]; then printf '\n'; fi; }

    csize=$(stat -c %s control.tar.xz)
    {
      printf '!<arch>\n'
      arhdr debian-binary 4; printf '2.0\n'
      arhdr control.tar.xz "$csize"; cat control.tar.xz; pad "$csize"
    } > $out

    hdr_off=$(stat -c %s $out)
    arhdr data.tar.xz 0 >> $out
    tar --format=gnu --owner=0 --group=0 --numeric-owner --mtime=@0 \
        --sort=name --mode=u+w,go-w,a+rX --hard-dereference \
        -cf - -C root . \
      | xz -T"$NIX_BUILD_CORES" -9e -c >> $out
    end=$(stat -c %s $out)
    dsize=$(( end - hdr_off - 60 ))
    arhdr data.tar.xz "$dsize" | dd of=$out bs=1 seek="$hdr_off" conv=notrunc status=none
    pad "$dsize" >> $out

    runHook postInstall
  '';

  dontFixup = true;

  meta = {
    description = "ANNO 1404 – Königsedition als Debian-Paket (ohne Spieldaten)";
    license = lib.licenses.mit;
    platforms = [ "x86_64-linux" ];
  };
}
