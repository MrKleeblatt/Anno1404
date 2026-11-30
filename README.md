# ANNO 1404 – Königsedition unter Linux (Wine)

**AppImage**, **Debian-Paket** und **Nix-Paket** für die eigene DVD der
Königsedition, gebaut aus einer `flake.nix`. Die Pakete enthalten Wine, DXVK
und den Starter, aber **keine Spieldaten**: Beim ersten Start wird die DVD –
eingelegt oder als `.iso`-Abbild – einmalig eingelesen (ca. 4 GB, einige
Minuten). Danach wird sie nicht mehr gebraucht.

## Bauen

```sh
nix build .#appimage -o result-appimage
nix build .#deb      -o result-deb
nix build .#anno1404 -o result-nix
```

## Installieren

| Format | Für | Start |
|---|---|---|
| AppImage (ca. 130 MB) | übliche x86_64-Distributionen (FUSE, X11, OpenGL) | `./ANNO_1404_….AppImage` – legt beim ersten Start einen Startmenü-Eintrag an |
| .deb (ca. 100 MB) | Debian 12/13, Ubuntu (keine i386-Multiarch) | `sudo apt install ./anno1404-koenigsedition_….deb`, dann Startmenü oder `anno1404` |
| Nix | NixOS | `nix run .` oder `nix profile install .#anno1404` |

In einer NixOS-Flake-Konfiguration:

```nix
inputs.anno1404.url = "github:MrKleeblatt/Anno1404";
environment.systemPackages = [ inputs.anno1404.packages.x86_64-linux.default ];
```

Unter NixOS läuft das AppImage nicht direkt (das portable Wine findet die
Systembibliotheken nicht); dort das Nix-Paket nehmen.

## DVD einlesen

Beim ersten Start sucht der Starter eine eingelegte DVD. Findet er keine,
fragt er nach einem `.iso`-Abbild (mit zenity/kdialog, sonst mit einem
Wine-Dialog). Von Hand:

```sh
anno1404 import                           # DVD suchen bzw. nachfragen
anno1404 import anno1404-koenigsedition.iso
anno1404 import /dev/sr0
```

Abbilder und DVDs werden per `udisksctl` ohne Root-Rechte eingehängt (ohne
udisks: selbst einhängen und den Ordner angeben). Dann läuft das
Original-Setup unbeaufsichtigt mit einer Antwortdatei
(`launcher/setup.iss`) in einem Wegwerf-Prefix – es gelten die
Lizenzbedingungen von Ubisoft. Das Ergebnis wird gegen
`launcher/anno1404-files.sha256` geprüft; eine beschädigte DVD oder eine andere
Version fällt so auf.

## Bedienung

```sh
anno1404                      # ANNO 1404 Venedig
anno1404 original             # ohne Addon
anno1404 info                 # Status, Pfade, Wine-Version, Renderer, Spielstände
anno1404 import [QUELLE]
anno1404 renderer [auto|dxvk|wined3d]
anno1404 savedir [ORDNER|default]
anno1404 desktop [install|remove|off]
anno1404 backup-activation  DATEI.tar.gz
anno1404 restore-activation DATEI.tar.gz
anno1404 help
```

Beim AppImage statt `anno1404` den Dateinamen des AppImage verwenden.

**Grafik:** Der Starter nimmt DXVK (Vulkan) bei AMD (`amdgpu`), NVIDIA ab
Treiber 510 und Intel ab Skylake, sonst Wines OpenGL-Renderer (wined3d).
DXVK braucht Vulkan 1.3; ohne passende GPU beendet sich das Spiel sofort.
Einmalig überstimmen: `ANNO1404_DXVK=1` bzw. `=0`.

**Spielstände:** standardmäßig im Ordner `Documents/ANNO 1404 Venedig/Savegames`
des Home-Verzeichnisses. `anno1404 savedir ORDNER` lenkt den
Dokumente-Ordner des Spiels um und verschiebt vorhandene Spielstände mit.

**Aktivierung:** Das Spiel aktiviert sich beim ersten Start eines neuen Prefix
online (anfangs 3 Aktivierungen). Danach läuft es offline. Die Aktivierung
mit `backup-activation` sichern – das Archiv enthält die Seriennummer.

## Dateien

Relativ zum Home-Verzeichnis:

| Was | Ort |
|---|---|
| Eingelesene Spieldaten (`game`, `redist`, `icons`; änderbar über `ANNO1404_GAMEDATA`) | `.local/share/anno1404` |
| Wine-Prefix (alle Varianten gemeinsam, änderbar über `ANNO1404_PREFIX`) | `.local/share/anno1404/prefix` |
| Einstellungen des Starters | `.config/anno1404/config` |
| Spielstände | `Documents/ANNO 1404 Venedig/Savegames` |

Relativ zum Prefix:

| Was | Ort |
|---|---|
| Aktivierung | `drive_c/ProgramData/Solidshield` |
| Profile, Erfolge | `drive_c/users/<Benutzer>/AppData/Roaming/Ubisoft/Anno1404/Profiles` |
| Spieleinstellungen | `drive_c/users/<Benutzer>/AppData/Roaming/Ubisoft/Anno1404Addon/Config` |
| DXVK-Logs | `dxvk-logs` |

## Antwortdatei neu aufzeichnen

Nur nötig, wenn sich das Setup ändert: in einem frischen Prefix
`setup.exe /r /f1C:\setup.iss` ausführen, durchklicken (Standard,
Windows-Firewall abwählen, Grafikanpassung „Nein“) und die Datei nach
`launcher/setup.iss` kopieren.

## Fehlersuche

* Wine-Ausgaben: `WINEDEBUG=err+all anno1404`
* Wine-Einstellungen: `anno1404 winecfg`
* Startet das Spiel mit DXVK nicht: `dxvk-logs/Addon_dxgi.log` im Prefix
  ansehen, `ANNO1404_DXVK=0` probieren.
