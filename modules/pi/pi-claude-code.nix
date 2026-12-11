{ fetchFromGitHub, stdenvNoCC }:
stdenvNoCC.mkDerivation {
  pname = "pi-claude-code";
  version = "0.1.0-unstable-2026-11-05";

  src = fetchFromGitHub {
    owner = "earendil-works";
    repo = "pi-claude-code";
    rev = "d5b5e04c314d3452d357174d16d10dda34daa2d2";
    hash = "sha256-86zfGr9YoM+I/PmWHDJb8AbcxhYC1m8aOeghJjvN414=";
  };

  installPhase = ''
    runHook preInstall
    mkdir -p $out
    cp -r src package.json $out/
    runHook postInstall
  '';
}