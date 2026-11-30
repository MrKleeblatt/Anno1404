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

Werkzeuge für Entwicklung und Releases (`gh`, `gpg`, `actionlint`,
`shellcheck`, `dpkg`) stellt die Devshell bereit: mit direnv einmalig
`direnv allow`, sonst `nix develop`.

## Installieren

| Format | Für | Start |
|---|---|---|
| AppImage (ca. 130 MB) | übliche x86_64-Distributionen (FUSE, X11, OpenGL) | `./ANNO_1404_….AppImage` – legt beim ersten Start einen Startmenü-Eintrag an |
| .deb (ca. 70 MB) | Debian 12/13, Ubuntu (keine i386-Multiarch) | über das [APT-Repository](#apt-repository) oder `sudo apt install ./anno1404-koenigsedition_….deb`, dann Startmenü oder `anno1404` |
| Nix | NixOS | `nix run .` oder `nix profile install .#anno1404` |

### APT-Repository

```sh
sudo install -d -m 0755 /etc/apt/keyrings
curl -fsSL https://mrkleeblatt.github.io/Anno1404/anno1404.gpg \
  | sudo tee /etc/apt/keyrings/anno1404.gpg >/dev/null
echo "deb [signed-by=/etc/apt/keyrings/anno1404.gpg] https://mrkleeblatt.github.io/Anno1404 stable main" \
  | sudo tee /etc/apt/sources.list.d/anno1404.list
sudo apt update
sudo apt install anno1404
```

Updates kommen danach mit `apt upgrade`. Den Fingerabdruck des Schlüssels
zeigt die Seite des Repositorys an.

### NixOS

In einer NixOS-Flake-Konfiguration, am einfachsten über das Overlay:

```nix
{
  inputs.anno1404.url = "github:MrKleeblatt/Anno1404";

  outputs = { nixpkgs, anno1404, ... }: {
    nixosConfigurations.meinrechner = nixpkgs.lib.nixosSystem {
      system = "x86_64-linux";
      modules = [
        ./configuration.nix
        ({ pkgs, ... }: {
          nixpkgs.overlays = [ anno1404.overlays.default ];
          environment.systemPackages = [ pkgs.anno1404 ];
        })
      ];
    };
  };
}
```

Das Overlay baut das Paket mit dem nixpkgs der eigenen Konfiguration, also
mit deren Wine. Wer genau das hier getestete Wine (11.0) möchte, nimmt
stattdessen das fertige Paket:
`environment.systemPackages = [ inputs.anno1404.packages.x86_64-linux.default ];`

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
anno1404 config [edit|path|template]
anno1404 lutris [venedig|original]
anno1404 backup-activation  DATEI.tar.gz
anno1404 restore-activation DATEI.tar.gz
anno1404 uninstall [--all] [--yes]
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

## Einstellungen

`anno1404 config edit` legt `.config/anno1404/config.toml` (relativ zum
Home-Verzeichnis) mit allen Optionen als Kommentar an. Beispiel:

```toml
renderer = "dxvk"                 # auto | dxvk | wined3d
savedir  = "Nextcloud/Anno1404"   # Ordner für Spielstände
wine     = ".local/share/lutris/runners/wine/wine-ge-8-26-x86_64/bin"

[env]
DXVK_HUD = "fps"
```

Relative Pfade gelten relativ zum Home-Verzeichnis. `anno1404 config` zeigt die
wirksamen Werte und woher sie stammen. Reihenfolge: Umgebungsvariable
(`ANNO1404_DXVK`, `ANNO1404_SAVEDIR`, `ANNO1404_PREFIX`, `ANNO1404_GAMEDATA`,
`ANNO1404_WINE_BIN`, `ANNO1404_CONFIG`) vor Datei vor Standardwert.
Befehle wie `anno1404 renderer dxvk` schreiben in dieselbe Datei.

## Lutris

```sh
anno1404 lutris            # ANNO 1404 Venedig
anno1404 lutris original   # zusätzlich das Hauptspiel ohne Addon
```

Erzeugt ein Lutris-Installationsskript (`.local/share/anno1404/lutris-*.yml`)
und öffnet es in Lutris; dort nur noch „Install“ klicken. Ohne Lutris im `PATH`
die Datei in Lutris über „+“ → „Ein lokales Installationsskript installieren“
wählen. Der Eintrag nutzt den Runner „Linux“ und startet diesen Starter – das
Einlesen der DVD, DXVK und der Spielstand-Ordner funktionieren also wie
gewohnt. Ein Wine aus Lutris (z. B. Wine-GE) lässt sich per `wine = …` in der
Konfiguration wählen. Beim AppImage das Skript aus dem AppImage heraus
erzeugen (`./ANNO_….AppImage lutris`), dann zeigt der Eintrag auf das AppImage.

## Dateien

Relativ zum Home-Verzeichnis:

| Was | Ort |
|---|---|
| Eingelesene Spieldaten (`game`, `redist`, `icons`; änderbar über `ANNO1404_GAMEDATA`) | `.local/share/anno1404` |
| Wine-Prefix (alle Varianten gemeinsam, änderbar über `ANNO1404_PREFIX`) | `.local/share/anno1404/prefix` |
| Einstellungen des Starters | `.config/anno1404/config.toml` |
| Spielstände | `Documents/ANNO 1404 Venedig/Savegames` |

Relativ zum Prefix:

| Was | Ort |
|---|---|
| Aktivierung | `drive_c/ProgramData/Solidshield` |
| Profile, Erfolge | `drive_c/users/<Benutzer>/AppData/Roaming/Ubisoft/Anno1404/Profiles` |
| Spieleinstellungen | `drive_c/users/<Benutzer>/AppData/Roaming/Ubisoft/Anno1404Addon/Config` |
| DXVK-Logs | `dxvk-logs` |

## Deinstallieren

`apt remove`, das Entfernen aus der NixOS-Konfiguration oder das Löschen des
AppImage entfernen nur das Programm. Was der Starter im Home-Verzeichnis
angelegt hat, löscht vorher:

```bash
anno1404 uninstall         # Spieldaten, Icons, Startmenü-Eintrag, Lutris-Skripte, Einstellungen
anno1404 uninstall --all   # zusätzlich das Wine-Prefix samt Aktivierung
```

Der Befehl zeigt erst an, was gelöscht wird, und fragt nach (`--yes` überspringt
das). Ohne `--all` bleibt das Prefix mit der Aktivierung erhalten, ein späteres
Neueinlesen der DVD kostet dann keine neue Aktivierung. Mit `--all` wird die
Aktivierung vorher nach `~/anno1404-aktivierung-<Datum>.tar.gz` gesichert.
Spielstände werden nie gelöscht. Danach das Programm selbst entfernen
(`sudo apt remove anno1404-koenigsedition`, NixOS-Konfiguration bzw.
`nix profile remove anno1404`, AppImage-Datei löschen).

## Releases und APT-Repository

Ein Tag `v*` startet `.github/workflows/release.yml`: AppImage, .deb und
Flake-Archiv kommen an das GitHub-Release, und `ci/build-apt-repo.sh` baut
daraus ein signiertes APT-Repository auf GitHub Pages.

Einmalige Einrichtung:

1. Eigenen Signierschlüssel nur für dieses Repository erzeugen (ohne
   Passphrase; geschützt wird er als GitHub-Secret):

   ```sh
   gpg --batch --passphrase '' --quick-gen-key \
     "Anno1404 APT <66536608+MrKleeblatt@users.noreply.github.com>" ed25519 sign never
   gpg --armor --export-secret-keys "Anno1404 APT" > apt-signing-key.asc
   ```

2. Inhalt von `apt-signing-key.asc` als Secret `APT_SIGNING_KEY` hinterlegen
   (Settings → Secrets and variables → Actions), danach die Datei löschen
   bzw. sicher verwahren.
3. Settings → Pages → Source: „GitHub Actions“.
4. Settings → Environments → `github-pages` → Deployment branches and tags:
   Regel für Tags `v*` hinzufügen (sonst darf ein Tag nicht veröffentlichen).

Ohne das Secret entsteht nur das Release, das APT-Repository wird übersprungen.

Die Version des .deb kommt aus dem Tag (`v1.7` → `1.7`); der Workflow übergibt
ihn als `ANNO1404_RELEASE` an `nix build --impure .#deb`. Lokal gebaute Pakete
heißen `0~dev.<Commit-Zeit>` und sind damit älter als jedes Release. Tags
müssen also nur aufsteigend vergeben werden, in `nix/deb.nix` ist nichts mehr
von Hand zu erhöhen.

## Lizenzen

Starter und Paketbeschreibungen: MIT. Die Pakete enthalten Wine (LGPL 2.1+,
Quellen: [WineHQ](https://gitlab.winehq.org/wine/wine),
Builds: [Kron4ek/Wine-Builds](https://github.com/Kron4ek/Wine-Builds)),
DXVK (zlib, [doitsujin/dxvk](https://github.com/doitsujin/dxvk)) und im
AppImage icoutils (GPL 3, [nongnu.org/icoutils](https://www.nongnu.org/icoutils/))
samt glibc, libpng und zlib. ANNO 1404 selbst gehört Ubisoft und ist nicht
enthalten.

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
