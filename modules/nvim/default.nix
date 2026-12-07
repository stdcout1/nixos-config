{ lib, config, pkgs, ... }:
with lib;
let
  cfg = config.modules.nvim;
  nvim-lsp-zero = pkgs.vimUtils.buildVimPlugin {
    name = "nvim-lsp-zero";
    src = pkgs.fetchFromGitHub {
      owner = "VonHeikemen";
      repo = "lsp-zero.nvim";
      rev = "0d79f282566a95b0d6b2f1aab9ada54c3de0f92e"; #branch 2.X ... need to update manually 
      sha256 = "sha256-SvshWzbgLsY2+l32R6+zkXurlIqUeMbKNUzI5B1ygIA=";
    };
  };
  gruvbox-nvim = pkgs.vimUtils.buildVimPlugin {
    name = "gruvbox.nvim";
    src = pkgs.fetchFromGitHub {
      owner = "ellisonleao";
      repo = "gruvbox.nvim";
      rev = "96a8ec336fb48a11cefbd57508888361431aac26";
      sha256 = "sha256-BLhZGijGF03UFiyMJ66C1ZLDRqAo1C80ekHcBm1PGoY=";
    };
  };
in
{
  options.modules.nvim = { enable = mkEnableOption "nvim"; };
  config = mkIf cfg.enable {

    home.file.".config/nvim/settings.lua".source = ./init.lua;
    # plugin specific lua config
    home.file.".config/nvim/remaps" = {
      source = ./remaps;
      recursive = true;
    };
    home.packages = with pkgs; [

      # Nix
      nil
      nixpkgs-fmt

      # Lua
      lua-language-server
      stylua

      # Rust + gcc
      rustc
      cargo
      rust-analyzer
      gcc
      rustfmt

      # for lsp-zero
      ripgrep
      unzip

      # Python
      python314
      pyright
      ruff

      # C and cpp
      clang-tools #c and cpp
      gnumake

      # Web dev
      typescript-language-server
      nodejs
      tailwindcss

      # Elm
      elmPackages.elm-language-server
      elmPackages.elm
      elmPackages.elm-format
      elmPackages.elm-live

      # Haskell
      haskell-language-server

      # Elixir
      beamPackages.elixir
      beamPackages.elixir-ls

      # LaTex 

      (texliveMedium.withPackages (ps: with ps; [ listings xcolor tcolorbox pgf environ ]))

    ];

    programs.neovim = {
      enable = true;
      defaultEditor = true;
      #these two are default changes...
      withRuby = false;
      withPython3 = false;
      plugins = with pkgs.vimPlugins; [
        vim-nix
        #dependencies
        plenary-nvim
        nvim-lspconfig
        cmp-nvim-lsp
        markdown-preview-nvim
        {
          plugin = onehalf;
          type = "viml";
          config = ''
            set background=dark
            colorscheme onehalfdark
            hi Normal guibg=NONE ctermbg=NONE
            hi LineNr guibg=NONE ctermbg=NONE
            hi SignColumn guibg=NONE ctermbg=NONE
            hi EndOfBuffer guibg=NONE ctermbg=NONE
            hi Visual cterm=none ctermbg=darkgrey ctermfg=white
          '';
        }
        {
          plugin = impatient-nvim;
          type = "lua";
          config = "require('impatient')";
        }
        {
          plugin = lualine-nvim;
          type = "lua";
          config = "require('lualine').setup()";
        }
        {
          plugin = telescope-nvim;
          type = "lua";
          config = builtins.readFile (./remaps/telescope.lua);
        }

        {
          plugin = indent-blankline-nvim;
          type = "lua";
          config = "require('ibl').setup()";
        }
        {
          plugin = comment-nvim;
          type = "lua";
          config = "require('Comment').setup()";
        }
        cmp-path
        cmp-buffer
        nvim-cmp
        luasnip
        cmp_luasnip
        friendly-snippets #sources for nvim-cmp
        {
          plugin = nvim-lsp-zero;
          type = "lua";
          config = builtins.readFile (./remaps/lsp-zero.lua);
        }
        {
          plugin = rustaceanvim;
          type = "lua";
          config = builtins.readFile (./remaps/rustaceanvim.lua);
        }
        {
          plugin = vimtex;
          type = "viml";
          config = builtins.readFile (./remaps/vimtex.vim);
        }
        cmp-vimtex
        {
          plugin = nvim-treesitter.withAllGrammars;
          type = "lua";
          config = builtins.readFile (./remaps/treesitter.lua);
        }
        {
          plugin = crates-nvim;
          type = "lua";
          config = builtins.readFile (./remaps/crates.lua);
        }
        {
          plugin = copilot-lua;
          type = "lua";
          config = builtins.readFile (./remaps/copilot.lua);
        }
        {
          plugin = nvim-surround;
          type = "lua";
          config = "require('nvim-surround').setup({})";
        }
        {
          plugin = nvim-autopairs;
          type = "lua";
          config = "require('nvim-autopairs').setup {}";
        }
        {
          plugin = hop-nvim;
          type = "lua";
          config = builtins.readFile (./remaps/hop.lua);
        }
        {
          plugin = harpoon;
          type = "lua";
          config = builtins.readFile (./remaps/harpoon.lua);
        }
        {
          plugin = undotree;
          type = "lua";
          config = builtins.readFile (./remaps/undotree.lua);
        }
        {
          plugin = vim-fugitive;
          type = "lua";
          config = builtins.readFile (./remaps/vim-fugitive.lua);
        }
      ];

      extraConfig = ''
        luafile ~/.config/nvim/settings.lua
      '';
    };
  };
}

