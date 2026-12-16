{
  stdenvNoCC,
  fetchurl,
}: let
  version = "2.0.1";
  releaseAssets = {
    aarch64-darwin = {
      name = "duckdb-cli-osx-universal.tar.gz";
      sha256 = "9d6ea079e8c3b5698f559fc64e7e5e43dd21a51e8a618b29b18de4716299ca40";
    };
    x86_64-linux = {
      name = "duckdb-cli-linux-amd64-musl.tar.gz";
      sha256 = "a4b71ca703c143b1ee198a1d2d4c49778fc6660157098782acb94973a3ebcea1";
    };
  };
  releaseAsset = releaseAssets.${stdenvNoCC.hostPlatform.system};
in
  stdenvNoCC.mkDerivation {
    pname = "duckdb-cli";
    inherit version;
    src = fetchurl {
      url = "https://github.com/duckdb/duckdb/releases/download/v${version}/${releaseAsset.name}";
      inherit (releaseAsset) sha256;
    };
    sourceRoot = ".";
    dontConfigure = true;
    dontBuild = true;
    installPhase = ''
      install -Dm755 duckdb $out/bin/duckdb
    '';
  }
