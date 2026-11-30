{
  description = "ANNO 1404 – Königsedition unter Wine: Nix-Paket, AppImage und Debian-Paket (Spieldaten werden von der eigenen DVD eingelesen)";

  # Gleiche nixpkgs-Revision wie das System, auf dem die Installation getestet wurde
  # (Wine 11.0).
  inputs.nixpkgs.url = "github:NixOS/nixpkgs/0dc498bfe49baeb18b0f9891e800b53bb2603193";

  outputs = { self, nixpkgs }:
    let
      system = "x86_64-linux";
      pkgs = nixpkgs.legacyPackages.${system};
      version = "1.2";


      common = pkgs.callPackage ./nix/common.nix { inherit version; };
      portableWine = pkgs.callPackage ./nix/portable-wine.nix { };
      dxvk = pkgs.callPackage ./nix/dxvk.nix { };
    in
    {
      packages.${system} = rec {
        anno1404 = pkgs.callPackage ./nix/anno1404.nix {
          inherit common dxvk version;
          wine = pkgs.wineWow64Packages.stable;
        };
        appimage = pkgs.callPackage ./nix/appimage.nix {
          inherit common portableWine dxvk version;
        };
        deb = pkgs.callPackage ./nix/deb.nix {
          inherit common portableWine dxvk version;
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
