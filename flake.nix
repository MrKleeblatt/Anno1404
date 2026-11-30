{
  description = "ANNO 1404 – Königsedition unter Wine: Nix-Paket, AppImage und Debian-Paket (nur private Nutzung)";

  # Gleiche nixpkgs-Revision wie das System, auf dem die Installation getestet wurde
  # (Wine 11.0).
  inputs.nixpkgs.url = "github:NixOS/nixpkgs/0dc498bfe49baeb18b0f9891e800b53bb2603193";

  outputs = { self, nixpkgs }:
    let
      system = "x86_64-linux";
      pkgs = import nixpkgs {
        inherit system;
        config.allowUnfreePredicate = pkg:
          nixpkgs.lib.hasPrefix "anno1404" (pkg.pname or "")
          || nixpkgs.lib.hasPrefix "ANNO_1404" (pkg.name or "")
          || nixpkgs.lib.hasPrefix "anno1404" (pkg.name or "");
      };
      version = "1.2";

      # Die installierten Spieldaten (game/ + redist/) – proprietär, daher nicht
      # herunterladbar. Einmalig von Hand in den Store legen, siehe README.md.
      payload = pkgs.requireFile {
        name = "anno1404-koenigsedition-payload";
        hashMode = "recursive";
        hash = "sha256-wJc3pP02BIdjahK4cZPnZNGnlT2Pk3Fa3RW1g5rtscc=";
        message = ''
          Die Spieldaten von ANNO 1404 – Königsedition fehlen im Nix-Store.
          Verzeichnis "anno1404-koenigsedition-payload" (mit game/ und redist/)
          erzeugen (siehe README.md) und hinzufügen mit:

            nix-store --add-fixed --recursive sha256 ./anno1404-koenigsedition-payload
        '';
      };

      common = pkgs.callPackage ./nix/common.nix { inherit payload version; };
      portableWine = pkgs.callPackage ./nix/portable-wine.nix { };
      dxvk = pkgs.callPackage ./nix/dxvk.nix { };
    in
    {
      packages.${system} = rec {
        anno1404 = pkgs.callPackage ./nix/anno1404.nix {
          inherit common payload dxvk version;
          wine = pkgs.wineWow64Packages.stable;
        };
        appimage = pkgs.callPackage ./nix/appimage.nix {
          inherit common payload portableWine dxvk version;
        };
        deb = pkgs.callPackage ./nix/deb.nix {
          inherit common payload portableWine dxvk version;
        };
        inherit portableWine dxvk;
        default = anno1404;
      };

      apps.${system}.default = {
        type = "app";
        program = "${self.packages.${system}.anno1404}/bin/anno1404";
      };
    };
}
