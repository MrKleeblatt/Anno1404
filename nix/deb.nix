# Debian-Paket (amd64) mit portablem Wine unter /opt/anno1404.
# Das .deb wird ohne Zwischenkopie der Spieldaten zusammengesetzt: data.tar
# wird direkt aus dem Store gestreamt und in das ar-Archiv geschrieben.
{ lib, stdenvNoCC, writeText, gnutar, zstd, xz
, common, payload, portableWine, dxvk, version }:

let
  debVersion = "${version}-1";
  depends = lib.concatStringsSep ", " [
    "bash" "diffutils" "hicolor-icon-theme"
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
    "libgl1-mesa-dri" "libpulse0" "libvulkan1" "mesa-vulkan-drivers"
  ];

  # @INSTALLED@ wird beim Bauen durch die Größe in KiB ersetzt.
  control = writeText "control" ''
    Package: anno1404-koenigsedition
    Version: ${debVersion}
    Architecture: amd64
    Maintainer: Lokaler Build <root@localhost>
    Installed-Size: @INSTALLED@
    Depends: ${depends}
    Recommends: ${recommends}
    Section: non-free/games
    Priority: optional
    Description: ANNO 1404 - Königsedition (Wine, private Paketierung)
     ANNO 1404 inklusive Venedig-Addon, lauffähig über ein mitgeliefertes
     portables Wine 11.0 (wow64, keine i386-Multiarch nötig). Auf
     Grafikkarten mit guter Vulkan-Unterstützung wird automatisch DXVK genutzt.
     .
     Enthält proprietäre Spieldaten. Nur für den privaten Gebrauch.
  '';

  readme = writeText "README.Debian" ''
    ANNO 1404 – Königsedition (private Paketierung, nicht weitergeben)

    Start: "anno1404" oder über das Startmenü. Beim ersten Start wird
    ~/.local/share/anno1404/prefix angelegt; danach fragt das Spiel nach der
    Seriennummer (Online-Aktivierung). Hilfe: "anno1404 help".
  '';
in
stdenvNoCC.mkDerivation {
  name = "anno1404-koenigsedition_${debVersion}_amd64.deb";
  dontUnpack = true;
  nativeBuildInputs = [ gnutar zstd xz ];

  buildPhase = ''
    runHook preBuild

    r=root
    mkdir -p $r/opt/anno1404/bin $r/opt/anno1404/lib/anno1404 \
             $r/opt/anno1404/share/anno1404 $r/usr/games \
             $r/usr/share/applications $r/usr/share/doc/anno1404-koenigsedition
    cp ${common}/bin/anno1404 $r/opt/anno1404/bin/anno1404
    cp -a ${portableWine} $r/opt/anno1404/lib/anno1404/wine
    cp ${common}/share/anno1404/anno1404.reg $r/opt/anno1404/share/anno1404/
    cp -r ${dxvk} $r/opt/anno1404/share/anno1404/dxvk
    ln -s ../../opt/anno1404/bin/anno1404 $r/usr/games/anno1404
    cp ${common}/share/applications/anno1404.desktop $r/usr/share/applications/
    cp -r ${common}/share/icons $r/usr/share/
    cp ${readme} $r/usr/share/doc/anno1404-koenigsedition/README.Debian
    chmod -R u+w,go-w,a+rX $r

    installed=$(( $(du -sk --apparent-size $r | cut -f1) + $(du -skL --apparent-size ${payload} | cut -f1) ))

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
    arhdr data.tar.zst 0 >> $out
    tar --format=gnu --owner=0 --group=0 --numeric-owner --mtime=@0 \
        --sort=name --mode=u+w,go-w,a+rX --hard-dereference \
        --transform='flags=r;s|^game|./opt/anno1404/share/anno1404/game|;s|^redist|./opt/anno1404/share/anno1404/redist|' \
        -cf - -C root . -C ${payload} game redist \
      | zstd -T"$NIX_BUILD_CORES" -10 -q -c >> $out
    end=$(stat -c %s $out)
    dsize=$(( end - hdr_off - 60 ))
    arhdr data.tar.zst "$dsize" | dd of=$out bs=1 seek="$hdr_off" conv=notrunc status=none
    pad "$dsize" >> $out

    runHook postInstall
  '';

  dontFixup = true;

  meta = {
    description = "ANNO 1404 – Königsedition als Debian-Paket (private Paketierung)";
    license = lib.licenses.unfree;
    platforms = [ "x86_64-linux" ];
  };
}
