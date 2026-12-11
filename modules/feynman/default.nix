{ inputs, lib, config, ... }:

with lib;
let cfg = config.modules.feynman;
in
{
  imports = [
    inputs.feynman.homeModules.default
  ];
  options.modules.feynman = { enable = mkEnableOption "feynman"; };
  config = mkIf cfg.enable {
    programs.feynman = {
      enable = true;
      preview.enable = true;
    };
  };
}
