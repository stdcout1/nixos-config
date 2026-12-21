{ pkgs }:
pkgs.buildNpmPackage {
  pname = "pi-voice-extension";
  version = "1.0.0";
  src = ./.;
  npmDepsHash = "sha256-j5U3hNSA7l4y7I22LLhTVdBYRa7iK9SHxPeFjXydPpo=";
  npmFlags = [ "--legacy-peer-deps" ];
  npmRebuildFlags = [ "--ignore-scripts" ];
  dontNpmBuild = true;
  nativeBuildInputs = [ pkgs.autoPatchelfHook ];
  buildInputs = [
    pkgs.stdenv.cc.cc.lib
    pkgs.vulkan-loader
    pkgs.alsa-lib
  ];
  installPhase = ''
    runHook preInstall
    mkdir -p $out
    cp -r node_modules $out/node_modules
    rm -rf $out/node_modules/@koromix/koffi-linux-x64/musl_x64
    find $out/node_modules/@handy-computer/recorder/prebuilds -name '*.node' ! -name '*linux-x64-gnu*' -delete
    runHook postInstall
  '';
}
