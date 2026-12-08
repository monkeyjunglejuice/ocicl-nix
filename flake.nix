{
  description = "Ocicl packaged with Nix SBCL";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-unstable";
    ocicl-src = {
      url = "github:ocicl/ocicl/v2.21.0";
      flake = false;
    };
  };

  outputs = { nixpkgs, ocicl-src, ... }:
    let
      supportedSystems = [
        "aarch64-darwin"
        "x86_64-darwin"
        "aarch64-linux"
        "x86_64-linux"
      ];

      # The upstream ASDF definition is the authoritative version source.
      version =
        let
          lines = nixpkgs.lib.splitString "\n"
            (builtins.readFile "${ocicl-src}/ocicl.asd");
          versions = builtins.filter (match: match != null)
            (map (line: builtins.match
              ".*:version[[:space:]]+\"([0-9]+\\.[0-9]+\\.[0-9]+)\".*"
              line) lines);
        in
        builtins.head (builtins.head versions);

      mkOcicl = pkgs: pkgs.callPackage ./package.nix {
        src = ocicl-src;
        inherit version;
      };
    in
    {
      packages = nixpkgs.lib.genAttrs supportedSystems (system: {
        default = mkOcicl nixpkgs.legacyPackages.${system};
      });

      overlays.default = final: _prev: {
        ocicl = mkOcicl final;
      };
    };
}
