{
  description = "ANNO 1404 – Königsedition unter Wine: Nix-Paket, AppImage und Debian-Paket (Spieldaten werden von der eigenen DVD eingelesen)";

  # Gleiche nixpkgs-Revision wie das System, auf dem die Installation getestet wurde
  # (Wine 11.0).
  inputs.nixpkgs.url = "github:NixOS/nixpkgs/0dc498bfe49baeb18b0f9891e800b53bb2603193";

  outputs = { self, nixpkgs }:
    let
      system = "x86_64-linux";
      pkgs = nixpkgs.legacyPackages.${system};
      version = "1.2"; # Spielversion der Königsedition

      # Paketversion des .deb: aus dem Release-Tag, den der Workflow als
      # ANNO1404_RELEASE übergibt (v1.7 → 1.7; braucht nix build --impure).
      # Lokale Builds ohne Tag: 0~dev.<Commit-Zeit> – niedriger als jedes Release.
      debVersion =
        let
          tag = builtins.getEnv "ANNO1404_RELEASE";
          v = pkgs.lib.removePrefix "v" tag;
        in
        if tag == "" then "0~dev.${self.lastModifiedDate or "0"}"
        else if builtins.match "[0-9][0-9A-Za-z.+~]*" v != null then v
        else throw "ANNO1404_RELEASE='${tag}' ist kein gültiger Versions-Tag (erwartet z. B. v1.7)";


      # Natives Nix-Paket, gebaut mit dem übergebenen nixpkgs (dessen Wine).
      mkAnno1404 = p: p.callPackage ./nix/anno1404.nix {
        inherit version;
        common = p.callPackage ./nix/common.nix { inherit version; };
        dxvk = p.callPackage ./nix/dxvk.nix { };
        wine = p.wineWow64Packages.stable;
      };

      common = pkgs.callPackage ./nix/common.nix { inherit version; };
      portableWine = pkgs.callPackage ./nix/portable-wine.nix { };
      dxvk = pkgs.callPackage ./nix/dxvk.nix { };
    in
    {
      # Overlay für NixOS/Home Manager: stellt pkgs.anno1404 bereit, gebaut
      # gegen das nixpkgs der eigenen Konfiguration (eigenes Wine, kein zweites
      # nixpkgs im Store). Wer genau das getestete Wine will, nimmt stattdessen
      # packages.x86_64-linux.anno1404.
      overlays.default = final: prev: {
        anno1404 = mkAnno1404 final;
      };

      packages.${system} = rec {
        anno1404 = mkAnno1404 pkgs;
        appimage = pkgs.callPackage ./nix/appimage.nix {
          inherit common portableWine dxvk version;
        };
        deb = pkgs.callPackage ./nix/deb.nix {
          inherit common portableWine dxvk debVersion;
        };
        inherit portableWine dxvk;
        default = anno1404;
      };

      # Werkzeuge für Entwicklung und Releases: nix develop
      devShells.${system}.default = pkgs.mkShell {
        packages = with pkgs; [
          gh          # Repo, Secrets, Pages, Releases
          gnupg       # Signierschlüssel des APT-Repositorys
          actionlint  # prüft .github/workflows
          shellcheck  # prüft launcher/ und ci/
          dpkg        # .deb untersuchen
        ];
      };

      apps.${system}.default = {
        type = "app";
        program = "${self.packages.${system}.anno1404}/bin/anno1404";
      };
    };
}
