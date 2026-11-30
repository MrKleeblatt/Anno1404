#!/usr/bin/env bash
# Erzeugt ein signiertes APT-Repository (für GitHub Pages) aus .deb-Dateien.
#
#   ci/build-apt-repo.sh AUSGABEORDNER BASIS-URL PAKET.deb…
#
# Benötigt apt-ftparchive (Paket apt-utils) und gpg mit dem Signierschlüssel
# im Schlüsselbund; APT_KEY_ID wählt ihn aus (sonst der Standardschlüssel).
#
# Ergebnis:
#   anno1404.gpg                         öffentlicher Schlüssel (für signed-by)
#   dists/stable/{Release,InRelease,Release.gpg}
#   dists/stable/main/binary-amd64/Packages(.gz)
#   pool/main/a/anno1404-koenigsedition/*.deb
#   index.html                           Anleitung
set -euo pipefail

out=$1 base=${2%/}; shift 2
key=(); [[ -n ${APT_KEY_ID:-} ]] && key=(--local-user "$APT_KEY_ID")

pool=pool/main/a/anno1404-koenigsedition
bin=dists/stable/main/binary-amd64
mkdir -p "$out/$pool" "$out/$bin"
cp "$@" "$out/$pool/"
cd "$out"

apt-ftparchive packages pool > "$bin/Packages"
gzip -9 -n -k -f "$bin/Packages"

apt-ftparchive \
  -o APT::FTPArchive::Release::Origin=Anno1404 \
  -o APT::FTPArchive::Release::Label=Anno1404 \
  -o APT::FTPArchive::Release::Suite=stable \
  -o APT::FTPArchive::Release::Codename=stable \
  -o APT::FTPArchive::Release::Architectures=amd64 \
  -o APT::FTPArchive::Release::Components=main \
  -o "APT::FTPArchive::Release::Description=ANNO 1404 – Königsedition unter Linux (ohne Spieldaten)" \
  release dists/stable > dists/stable/Release.tmp
mv dists/stable/Release.tmp dists/stable/Release

gpg --batch --yes "${key[@]}" --clearsign -o dists/stable/InRelease dists/stable/Release
gpg --batch --yes "${key[@]}" --armor --detach-sign -o dists/stable/Release.gpg dists/stable/Release
gpg --batch --yes --export ${APT_KEY_ID:+"$APT_KEY_ID"} > anno1404.gpg
[[ -s anno1404.gpg ]] || { echo "build-apt-repo: kein öffentlicher Schlüssel exportiert" >&2; exit 1; }
fpr=$(gpg --batch --with-colons --show-keys anno1404.gpg | awk -F: '/^fpr/{print $10; exit}')

cat > index.html <<HTML
<!doctype html>
<html lang="de"><head><meta charset="utf-8"><title>ANNO 1404 – APT-Repository</title></head>
<body style="font-family:sans-serif;max-width:46em;margin:2em auto;line-height:1.5">
<h1>ANNO 1404 – Königsedition: APT-Repository</h1>
<p>Debian 12/13 und Ubuntu (amd64). Das Paket enthält <strong>keine Spieldaten</strong>;
beim ersten Start wird die eigene DVD bzw. ein .iso-Abbild eingelesen.</p>
<pre>sudo install -d -m 0755 /etc/apt/keyrings
curl -fsSL $base/anno1404.gpg | sudo tee /etc/apt/keyrings/anno1404.gpg &gt;/dev/null
echo "deb [signed-by=/etc/apt/keyrings/anno1404.gpg] $base stable main" \\
  | sudo tee /etc/apt/sources.list.d/anno1404.list
sudo apt update
sudo apt install anno1404</pre>
<p>Fingerabdruck des Signierschlüssels: <code>$fpr</code></p>
</body></html>
HTML
echo "APT-Repository erzeugt in $PWD (Schlüssel $fpr)"
