# ANNO 1404 – Königsedition unter Linux (Wine)

Private Paketierung der eigenen Spiel-DVD als **AppImage**, **Debian-Paket**
und **Nix-Flake**. Die Pakete enthalten die proprietären Spieldaten und sind
**nur für den eigenen Gebrauch** bestimmt – nicht weitergeben, nicht in ein
öffentliches Repository oder einen Binary-Cache hochladen.

## Aufbau

```
flake.nix               baut alle drei Formate
launcher/anno1404       gemeinsamer Starter (bash)
launcher/anno1404.reg   Registry-Einträge des Original-Setups
launcher/anno1404.desktop
nix/common.nix          Starter + Registry (UTF-16) + Icons aus Addon.exe
nix/anno1404.nix        Nix-Paket (Wine 11.0 aus nixpkgs)
nix/portable-wine.nix   portables Wine 11.0 wow64 (Kron4ek) für AppImage/.deb
nix/dxvk.nix            DXVK 3.1.1 (32-Bit-DLLs) für alle drei Formate
nix/appimage.nix        AppImage (Typ-2-Runtime + SquashFS/zstd)
nix/deb.nix             Debian-Paket (/opt/anno1404, /usr/games/anno1404)
```

Nicht im Repository (siehe `.gitignore`):

```
iso/anno1404-koenigsedition.iso     1:1-Abbild der DVD (+ .sha256)
build/                              Arbeitsdateien
```

Alle Varianten benutzen **dasselbe Wine-Prefix**
`~/.local/share/anno1404/prefix` (änderbar über `ANNO1404_PREFIX`). Die
Spieldaten selbst sind schreibgeschützt und werden bei jedem Start per
Symlink ins Prefix eingehängt.

Wo die veränderlichen Dateien liegen:

| Was | Ort |
|---|---|
| Spielstände | `~/Documents/ANNO 1404 Venedig/Savegames/` (Wine verlinkt „Dokumente“ auf das echte `~/Documents`); änderbar, siehe [Spielstand-Ordner](#spielstand-ordner) |
| Screenshots | `~/Documents/Anno 1404/Screenshots/` (sobald welche gemacht werden) |
| Spielerprofile, Erfolge | `<prefix>/drive_c/users/$USER/AppData/Roaming/Ubisoft/Anno1404/Profiles/` |
| Grafik-/Spieleinstellungen, Shader-Cache | `<prefix>/drive_c/users/$USER/AppData/Roaming/Ubisoft/Anno1404Addon/Config/` |
| Aktivierung | `<prefix>/drive_c/ProgramData/Solidshield/` |
| Einstellungen des Starters (Renderer, Spielstand-Ordner, Desktop-Eintrag) | `~/.config/anno1404/config` |
| Registry (u. a. gewähltes Profil) | `<prefix>/user.reg`, `<prefix>/system.reg` |

Die Spielstände überleben damit auch ein Löschen des Prefix.

## Bauen

Voraussetzung: Die Spieldaten („Payload“) liegen im Nix-Store. Auf diesem
Rechner ist das schon erledigt (GC-Root: `build/payload-gcroot`). Auf einem
anderen Rechner siehe [Payload neu erzeugen](#payload-neu-erzeugen).

```sh
nix build .#appimage -o result-appimage   # ANNO_1404_Koenigsedition-1.2-x86_64.AppImage
nix build .#deb      -o result-deb        # anno1404-koenigsedition_1.2-1_amd64.deb
nix build .#anno1404 -o result-nix        # Nix-Paket
```

`result-*` sind Symlinks in den Store; zum Mitnehmen einfach kopieren:
`cp -L result-appimage ~/ANNO_1404.AppImage`.

## Installieren und Starten

**AppImage** (beliebige x86_64-Distribution mit FUSE, X11 und OpenGL)

```sh
chmod +x ANNO_1404_Koenigsedition-1.2-x86_64.AppImage
./ANNO_1404_Koenigsedition-1.2-x86_64.AppImage            # Venedig
./ANNO_1404_Koenigsedition-1.2-x86_64.AppImage original   # ohne Addon
./ANNO_1404_Koenigsedition-1.2-x86_64.AppImage help
```

Beim ersten Spielstart legt das AppImage selbst einen **Startmenü-Eintrag**
an (`~/.local/share/applications/anno1404.desktop`, mit den Zusatzaktionen
„ohne Venedig“ und „Wine-Einstellungen“). Wird das AppImage verschoben, zieht
der nächste Start den Eintrag nach. Abschalten mit `… desktop off`, von Hand
anlegen mit `… desktop install`.

Ohne FUSE: `--appimage-extract-and-run` anhängen. Das AppImage nutzt die
Bibliotheken des Systems (X11, OpenGL/Mesa, Freetype, ALSA/Pulse, **GnuTLS**);
auf üblichen Desktop-Distributionen ist das alles vorhanden.

Unter NixOS lieber das **Nix-Paket** nehmen. Das AppImage läuft dort zwar über
`nix run nixpkgs#appimage-run -- ./ANNO_….AppImage` (getestet), aber
`appimage-run` entpackt es jedes Mal neu in `~/.cache/appimage-run` (≈ 5 GB),
und seiner Umgebung fehlt `libgnutls` – eine **Neuaktivierung** oder „Tor zur
Welt“ (HTTPS) sollte man darüber nicht versuchen.

**Debian / Ubuntu** (Debian 12/13, keine i386-Multiarch nötig)

```sh
sudo apt install ./anno1404-koenigsedition_1.2-1_amd64.deb
anno1404            # oder über das Startmenü
```

**Nix / NixOS**

```sh
nix run .                      # direkt starten
nix profile install .#anno1404 # ins Benutzerprofil (inkl. Startmenü-Eintrag)
```

Das .deb und das installierte Nix-Paket bringen den Startmenü-Eintrag selbst
mit. Wer das Nix-Paket nur per `nix run`/`result-nix` nutzt, kann mit
`anno1404 desktop install` einen Eintrag anlegen; der zeigt dann aber auf
einen Store-Pfad, der bei Updates ungültig wird.

oder in einer NixOS-Flake-Konfiguration:

```nix
inputs.anno1404.url = "git+file:///home/mrkleeblatt/Projects/anno1404";
# …
environment.systemPackages = [ inputs.anno1404.packages.x86_64-linux.default ];
```

## Grafik: DXVK oder wined3d

Alle drei Pakete enthalten **DXVK** (Direct3D über Vulkan). Der Starter wählt
den Renderer beim Start anhand der Grafikkarte (`/sys/class/drm`):

| Grafikkarte | Renderer |
|---|---|
| AMD mit `amdgpu`, NVIDIA mit proprietärem Treiber ≥ 510, Intel ab Skylake bzw. mit `xe` | **DXVK** |
| Intel Gen7/Gen8 (Ivy Bridge, Haswell, Broadwell, Bay Trail, Cherry View), `nouveau`, `radeon`, virtuelle GPUs | **wined3d** (OpenGL) |

DXVK braucht Vulkan 1.3. Ohne passende GPU beendet sich das Spiel sofort
(getestet auf der Intel HD 4000: „Device does not support Vulkan 1.3“).

```sh
anno1404 renderer              # aktuelle Wahl und Grund anzeigen
anno1404 renderer dxvk         # dauerhaft festlegen (~/.config/anno1404/config)
anno1404 renderer wined3d
anno1404 renderer auto         # wieder automatisch
ANNO1404_DXVK=1 anno1404       # nur für diesen Start (0 = wined3d)
```

Die DXVK-DLLs werden nach `syswow64` des Prefix kopiert; bei wined3d erzwingt
der Starter Wines eigene DLLs, so dass man beliebig wechseln kann. DXVK-Logs
landen in `<prefix>/dxvk-logs/`, der Shader-Cache in `<prefix>/drive_c/users/$USER/AppData/Local/`.
Für Debian ohne DXVK-fähige Treiber: `sudo apt install mesa-vulkan-drivers`
(AMD/Intel) bzw. den NVIDIA-Treiber.

## Spielstand-Ordner

```sh
anno1404 savedir                       # aktuellen Ort anzeigen
anno1404 savedir ~/Nextcloud/Anno1404  # festlegen
anno1404 savedir default               # zurück zu ~/Documents
ANNO1404_SAVEDIR=/pfad anno1404        # nur für diesen Start
```

Das Spiel legt seine Daten im Windows-Ordner „Dokumente“ ab. Der Starter lenkt
diesen Ordner für das Prefix über die Registry um (`Shell Folders\Personal`).
Im gewählten Ordner landen dann:

```
<Ordner>/ANNO 1404 Venedig/Savegames/   Spielstände (Venedig)
<Ordner>/ANNO 1404…/                    ggf. weitere Ordner (Original ohne Addon, Screenshots)
```

Beim Umstellen mit `anno1404 savedir` werden vorhandene `ANNO 1404*`-Ordner
vom alten an den neuen Ort **verschoben**. Liegt dort schon ein Ordner gleichen
Namens, bleibt der alte unangetastet. Spielerprofile und Erfolge bleiben im
Prefix.

## Aktivierung (Tagès/Solidshield)

* Beim ersten Start in einem **neuen** Prefix fragt das Spiel nach der
  Seriennummer und aktiviert sich **online**. Danach läuft es ohne Internet.
* Laut Hersteller-README sind anfangs **3 Aktivierungen** (PC-Konfigurationen)
  vorgesehen; weitere gibt es über den Ubisoft-Support. Auf derselben
  Hardware soll eine erneute Aktivierung kein neues Kontingent verbrauchen.
* Die Aktivierungsdaten liegen in `C:\ProgramData\Solidshield` des Prefix.
  Sichern und (auf derselben Hardware) zurückspielen:

  ```sh
  anno1404 backup-activation  ~/anno1404-aktivierung.tar.gz
  anno1404 restore-activation ~/anno1404-aktivierung.tar.gz
  ```

  Das Archiv enthält die **Seriennummer** – privat aufbewahren.

## Payload neu erzeugen

Falls der Store-Inhalt verloren geht oder auf einem anderen Rechner gebaut
werden soll:

1. ISO einhängen: `udisksctl loop-setup -r -f iso/anno1404-koenigsedition.iso`
2. Frisches Prefix anlegen und `D:` auf den Einhängepunkt zeigen lassen
   (`ln -s "/run/media/$USER/Anno 1404 GE" $WINEPREFIX/dosdevices/d:`).
3. `wine 'D:\setup.exe'` ausführen und mit den Standardpfaden installieren.
   (Der Starter beendet sich sofort; das eigentliche Setup läuft weiter.)
4. Payload zusammenstellen:

   ```sh
   mkdir -p payload/redist/{system32,syswow64}
   mv "$WINEPREFIX/drive_c/Program Files (x86)/Ubisoft/Related Designs/ANNO 1404 - Königsedition" payload/game
   # vom Setup installierte DirectX-DLLs (neuer als der Installationsbeginn):
   find $WINEPREFIX/drive_c/windows/system32  -maxdepth 1 -name '*.dll' -newer <Zeitstempel> -exec cp {} payload/redist/system32/ \;
   find $WINEPREFIX/drive_c/windows/syswow64 -maxdepth 1 -name '*.dll' -newer <Zeitstempel> -exec cp {} payload/redist/syswow64/ \;
   mv payload anno1404-koenigsedition-payload
   nix-store --add-fixed --recursive sha256 ./anno1404-koenigsedition-payload
   ```

   Weicht der Hash von dem in `flake.nix` ab, den neuen Hash übernehmen.
   Das Spiel nicht vorher starten: Der Payload darf keine Aktivierungsdaten
   oder Profile enthalten (die liegen ohnehin außerhalb von `game/`).

## Fehlersuche

* Wine-Ausgaben sehen: `WINEDEBUG=err+all anno1404`
* Wine-Einstellungen: `anno1404 winecfg`
* Pfade/Version prüfen: `anno1404 info`
* Testweise ein frisches Prefix: `ANNO1404_PREFIX=/tmp/anno-test anno1404`
  (verlangt dann eine neue Aktivierung – nur abbrechen, wenn nur getestet wird)
* Grafik: `anno1404 info` zeigt den gewählten Renderer. Startet das Spiel mit
  DXVK nicht, `<prefix>/dxvk-logs/Addon_dxgi.log` ansehen und testweise
  `ANNO1404_DXVK=0` probieren (siehe [Grafik](#grafik-dxvk-oder-wined3d)).
