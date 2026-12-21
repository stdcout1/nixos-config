{ inputs, lib, config, pkgs, ... }:

with lib;
let
  cfg = config.modules.pi-voice;

  piPkgs = inputs.pi.inputs.nixpkgs.legacyPackages.${pkgs.stdenv.hostPlatform.system};
  extension = piPkgs.callPackage ./extension { };

  model = pkgs.fetchurl {
    url = "https://huggingface.co/handy-computer/parakeet-unified-en-0.6b-gguf/resolve/7e948f21b7bdbac698d3318db9d350f1096f3b6c/parakeet-unified-en-0.6b-Q8_0.gguf";
    sha256 = "4b50b6dd862bf6e346929aaf4f5eaacec003bfa3f56462d6c874b41ef2f38795";
  };

  settings = pkgs.writeText "pi-voice.json" (builtins.toJSON {
    version = 1;
    backend.type = "transcribe-cpp";
    shortcut = "ctrl+space";
    preferredLanguages = [ "en" ];
    transcriptionLanguage = "en";
    chineseOutput = "simplified";
    microphone.type = "system-default";
    voiceActivityDetection = true;
    longformChunking = true;
    transcribeFileExposure = "direct";
    model = {
      source = "catalog";
      id = "parakeet-unified-en-0.6b";
      path = "${model}";
    };
  });
in
{
  options.modules.pi-voice = { enable = mkEnableOption "pi-voice"; };
  config = mkIf cfg.enable {
    programs.pi.coding-agent.extensions = [ "${extension}/node_modules/@earendil-works/pi-voice" ];

    home.packages = [ pkgs.ffmpeg-headless ];

    home.activation.piVoiceSettings = hm.dag.entryAfter [ "writeBoundary" ] ''
      target="$HOME/.pi/agent/pi-voice.json"
      run mkdir -p "$HOME/.pi/agent"
      if [ -f "$target" ]; then
        tmp="$(mktemp)"
        ${getExe pkgs.jq} --slurpfile pinned ${settings} '.model = $pinned[0].model' "$target" > "$tmp"
        run install -m600 "$tmp" "$target"
        rm -f "$tmp"
      else
        run install -m600 ${settings} "$target"
      fi
    '';
  };
}
