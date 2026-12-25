# Dev + build environment for the Blood port of Minecraft in this repo.
#
#   nix develop            # enter the shell (blood, clang, lld, git)
#   nix develop -c blood --version
#
# The `blood` package below is the official v0.0.23 linux-x86_64 release
# archive (binary + precompiled std-store kept together), verified by hash.
# Blood is pre-alpha: bump the version deliberately and re-run the tests --
# releases drop backward compatibility (each ships an api-diff.txt).
# nixpkgs is pinned by rev so the closure is reproducible.
{
  description = "minecraft-blood: a Blood port of Minecraft";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/b6018f87da91d19d0ab4cf979885689b469cdd41";

  outputs = { self, nixpkgs }:
    let
      system = "x86_64-linux";
      pkgs = import nixpkgs { inherit system; };

      blood = pkgs.stdenvNoCC.mkDerivation {
        pname = "blood";
        version = "0.0.23";
        src = pkgs.fetchurl {
          url = "https://github.com/anomalyco/blood/releases/download/v0.0.23/blood-0.0.23-linux-x86_64.tar.gz";
          sha256 = "sha256-Irx7SJZgffwNadq5HbVEFrlDZ7gWRud9EgVPaChm7Jo=";
        };
        dontUnpack = true;
        installPhase = ''
          runHook preInstall
          mkdir -p $out/bin
          tar -xzf $src -C $out
          ln -s $out/blood $out/bin/blood
          runHook postInstall
        '';
        meta = {
          description = "Blood systems language toolchain (v0.0.23 release)";
          homepage = "https://github.com/anomalyco/blood";
          platforms = [ "x86_64-linux" ];
        };
      };
    in {
      packages.${system} = {
        blood = blood;
        default = blood;
      };

      devShells.${system}.default = pkgs.mkShell {
        packages = with pkgs; [ blood clang lld git ];
        shellHook = ''
          export BLOOD_CC="$(command -v clang)"
        '';
      };
    };
}
