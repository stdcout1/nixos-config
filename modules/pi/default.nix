{ inputs, lib, config, ... }:

with lib;
let cfg = config.modules.pi;

in
{
  imports = [
    inputs.pi.homeModules.default
  ];
  options.modules.pi = { enable = mkEnableOption "pi"; };
  config = mkIf cfg.enable {
    programs.pi.coding-agent = {
      enable = true;
      settings = { };
    };
  };
}
