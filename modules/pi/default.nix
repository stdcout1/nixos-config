{ inputs, lib, config, pkgs, ... }:

with lib;
let
  cfg = config.modules.pi;

  mcp-nixos = pkgs.writeShellScriptBin "mcp-nixos" ''
    export PATH=${makeBinPath [ config.nix.package ]}:$PATH
    exec ${getExe pkgs.mcp-nixos} "$@"
  '';

  extensions = pkgs.callPackage ./extensions { };
  extensionPath = name: "${extensions}/node_modules/${name}";
  claudeCode = pkgs.callPackage ./pi-claude-code.nix { };
  llmAgents = inputs.llm-agents.packages.${pkgs.stdenv.hostPlatform.system};
  ppstack = inputs.ppstack.packages.${pkgs.stdenv.hostPlatform.system};
in
{
  imports = [
    inputs.pi.homeModules.default
  ];
  options.modules.pi = { enable = mkEnableOption "pi"; };
  config = mkIf cfg.enable {
    programs.pi.coding-agent = {
      enable = true;
      settings = {
        defaultTools = [ "+codemode" ];
      };
      rules = ''
        NEVER add a Co-Authored-By trailer or any other co-author attribution to git commits. Do not include "Generated with" or similar agent attribution in commits or PR descriptions either.
      '';
      extensions = map extensionPath [
        "@juicesharp/rpiv-ask-user-question"
        "billion-context"
        "openwiki"
        "pi-advisor-flow"
        "pi-subagents"
        "pi-web-access"
      ] ++ [ claudeCode ppstack.pstack ];
      mcp.mcpServers = {
        nixos = {
          command = "${mcp-nixos}/bin/mcp-nixos";
          description = "Search NixOS packages and options, Home Manager, flakes, the wiki and nix.dev.";
        };
        open-design = {
          command = getExe pkgs.openssh;
          args = [ "-T" "od-mcp" ];
          timeout = 300;
          description = "OpenDesign on design.nasirk.ca: list/create design projects, start design runs, read and write artifacts.";
        };
      };
    };

    programs.ssh = {
      enable = true;
      enableDefaultConfig = false;
      settings.od-mcp = {
        HostName = "mc.nasirk.ca";
        User = "od-mcp";
        IdentityFile = "~/.ssh/od-mcp";
        IdentitiesOnly = true;
        BatchMode = true;
        ServerAliveInterval = 30;
      };
    };

    programs.herdr = {
      enable = true;
      package = llmAgents.herdr;
      mutableSettings = true;
      settings = {
        onboarding = false;
        ui.sidebar.agents.rows = [
          [ "state_icon" "workspace" "tab" ]
          [ "agent" "state_text" ]
        ];
      };
    };

    programs.herdr.desktop = {
      enable = true;
      package = llmAgents.herdr-app;
      mutableSettings = true;
      settings.telemetry = false;
    };

    programs.herdr.core = {
      enable = true;
      package = llmAgents.herdr-core;
    };

    home.packages = with llmAgents; [
      claude-code
      mcp-nixos
    ];

    # pstack's statechart skill finds its pinned Lean 4.34.1, TLC, and Java through these, so it
    # never downloads them. Not added to home.packages: Lean bundles clang libs that collide
    # with clang-tools in the profile.
    home.sessionVariables = ppstack.statechartToolchain.passthru.env;
  };
}
