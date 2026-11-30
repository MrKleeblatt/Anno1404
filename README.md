# ANNO 1404 – Königsedition unter Linux (Wine)

Paketierung der eigenen Spiel-DVD als **AppImage**, **Debian-Paket** und
**Nix-Paket** aus einer `flake.nix`. Das Repository enthält **keine**
Spieldaten. Die gebauten Pakete schon – sie sind nur für den eigenen Gebrauch
und dürfen nicht weitergegeben werden.

## Bauen

Die installierten Spieldaten („Payload“) müssen im Nix-Store liegen, siehe
[Payload erzeugen](#payload-erzeugen).

```sh
nix build .#appimage -o result-appimage
nix build .#deb      -o result-deb
nix build .#anno1404 -o result-nix
```

## Installieren

| Format | Für | Start |
|---|---|---|
| AppImage | übliche x86_64-Distributionen (FUSE, X11, OpenGL) | `./ANNO_1404_….AppImage` – legt beim ersten Start einen Startmenü-Eintrag an |
| .deb | Debian 12/13, Ubuntu (keine i386-Multiarch) | `sudo apt install ./anno1404-koenigsedition_….deb`, dann Startmenü oder `anno1404` |
| Nix | NixOS | `nix run .` oder `nix profile install .#anno1404` |

In einer NixOS-Flake-Konfiguration:

```nix
inputs.anno1404.url = "github:MrKleeblatt/Anno1404";
environment.systemPackages = [ inputs.anno1404.packages.x86_64-linux.default ];
```

Unter NixOS läuft das AppImage nicht direkt (das portable Wine findet die
Systembibliotheken nicht); dort das Nix-Paket nehmen.

## Bedienung

```sh
anno1404                      # ANNO 1404 Venedig
anno1404 original             # ohne Addon
anno1404 info                 # Pfade, Wine-Version, Renderer, Spielstand-Ordner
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

## Payload erzeugen

1. DVD bzw. ISO einhängen und in einem frischen Wine-Prefix `setup.exe` mit
   den Standardpfaden ausführen. Das Spiel danach **nicht** starten.
2. Zusammenstellen:

   ```
   anno1404-koenigsedition-payload/
     game/              installiertes Spielverzeichnis „ANNO 1404 - Königsedition“
     redist/system32/   vom Setup installierte DirectX-DLLs (64-Bit)
     redist/syswow64/   dto. (32-Bit)
   ```

3. In den Store legen und bei abweichendem Hash `flake.nix` anpassen:

   ```sh
   nix-store --add-fixed --recursive sha256 ./anno1404-koenigsedition-payload
   ```

## Fehlersuche

* Wine-Ausgaben: `WINEDEBUG=err+all anno1404`
* Wine-Einstellungen: `anno1404 winecfg`
* Startet das Spiel mit DXVK nicht: `dxvk-logs/Addon_dxgi.log` im Prefix
  ansehen, `ANNO1404_DXVK=0` probieren.
