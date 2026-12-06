{ pkgs, lib, config, ... }:

with lib;

let
  cfg = config.modules.nix;
in
{
  options.modules.nix = {
    enable = mkEnableOption "user-level nix client config";

    remoteBuilds = mkOption {
      type = types.listOf types.str;
      default = [ ];
      example = [ "desktop" ];
      description = ''
        Hosts this machine delegates builds to. Written to
        <filename>$XDG_CONFIG_HOME/nix/machines</filename>; the remote side must
        trust the user (nix.settings.trusted-users) for
        <literal>nix-store --serve</literal> to accept it.
      '';
    };
  };

  config = mkIf cfg.enable {
    nix = {
      enable = true;
      distributedBuilds = cfg.remoteBuilds != [ ];
      buildMachines = map (host: {
        hostName = host;
        protocol = "ssh-ng";
        systems = [ "x86_64-linux" ];
        maxJobs = 4;
        sshUser = config.home.username;
        sshKey = "${config.home.homeDirectory}/.ssh/id_ed25519";
        # Otherwise ssh-ng refuses the first connection to an unknown host.
        # Filled from the machine's DNS name; the key is not verified here.
        publicHostKey = null;
      }) cfg.remoteBuilds;
    };
  };
}
