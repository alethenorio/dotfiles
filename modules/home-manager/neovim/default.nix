{
  config,
  pkgs,
  pkgs-unstable,
  dotfilesDir,
  ...
}:

let
  vtslsNodePackage = (pkgs.callPackage ../vtsls/default.nix { });
  # Workarounds for wrapping the unstable neovim package with the stable
  # nixpkgs wrapper used by home-manager:
  # - drop maintainers, which may not exist in stable
  # - expose the desktop file under the pre-0.13 name nvim.desktop, which the
  #   stable wrapper hard-codes (0.13 renamed it to org.neovim.nvim.desktop)
  # A symlinkJoin is used so neovim itself does not need rebuilding.
  neovim-unwrapped =
    let
      unstable = pkgs-unstable.neovim-unwrapped;
    in
    pkgs.symlinkJoin {
      name = "neovim-unwrapped-${unstable.version}";
      inherit (unstable) version lua passthru;
      paths = [ unstable ];
      postBuild = ''
        if [ -e ${unstable}/share/applications/org.neovim.nvim.desktop ]; then
          rm $out/share/applications/org.neovim.nvim.desktop
          ln -s ${unstable}/share/applications/org.neovim.nvim.desktop \
            $out/share/applications/nvim.desktop
        fi
      '';
      meta = unstable.meta // {
        maintainers = [ ];
      };
    };
  tree-sitter-fga = pkgs.tree-sitter.buildGrammar {
    language = "fga";
    version = "0.0.0+rev=e763d12";
    src = pkgs.fetchFromGitHub {
      owner = "matoous";
      repo = "tree-sitter-fga";
      rev = "e763d12cfd8569494215f304bc2b0074c84709e9";
      hash = "sha256-d1gvEoJosBcEiq4fxb+1LFcdSkuOWGXyG1cC44Lo19o=";
    };
    meta.homepage = "https://github.com/matoous/tree-sitter-fga";
  };
in
# which-key-nvim = pkgs.vimUtils.buildVimPlugin {
#   pname = "which-key.nvim";
#   version = "v3.13.2";
#   src = pkgs.fetchFromGitHub {
#     owner = "folke";
#     repo = "which-key.nvim";
#     rev = "6c1584eb76b55629702716995cca4ae2798a9cca";
#     sha256 = "sha256-nv9s4/ax2BoL9IQdk42uN7mxIVFYiTK+1FVvWDKRnGM=";
#   };
#   meta.homepage = "https://github.com/folke/which-key.nvim/";
# };
{
  home.packages = with pkgs; [
    actionlint
    # use unstable because buf 1.45.0 which contains
    # the buf LSP is not yet available in stable
    pkgs-unstable.buf
    pkgs-unstable.delve
    eslint_d
    fd
    gci
    gofumpt
    golines
    pkgs-unstable.gopls
    gotools
    lua-language-server
    nil
    nixfmt
    prettierd
    stylua
    terraform
    terraform-ls
    tflint
    trivy
    vtslsNodePackage."@vtsls/language-server"
    yaml-language-server
    yamlfmt
    yamllint
  ];
  programs = with pkgs-unstable; {
    ripgrep.enable = true;
    neovim = {
      enable = true;
      package = neovim-unwrapped;
      # package = unstable.pkgs.neovim-unwrapped;
      viAlias = true;
      vimAlias = true;
      # Adopt the 26.05 defaults: this config is Lua-based and uses no Ruby/Python
      # remote providers, so disabling them shrinks the closure.
      withRuby = false;
      withPython3 = false;
      # https://github.com/NixOS/nixpkgs/blob/nixpkgs-unstable/pkgs/applications/editors/vim/plugins/generated.nix
      plugins = [
        # lazy-nix-helper-nvim
        vimPlugins.alpha-nvim
        vimPlugins.catppuccin-nvim
        vimPlugins.cmp_luasnip
        vimPlugins.cmp-buffer
        vimPlugins.cmp-cmdline
        vimPlugins.cmp-nvim-lsp
        vimPlugins.cmp-path
        vimPlugins.conform-nvim
        vimPlugins.FixCursorHold-nvim
        vimPlugins.friendly-snippets
        vimPlugins.FTerm-nvim
        vimPlugins.gitsigns-nvim
        vimPlugins.lazy-nvim
        pkgs-unstable.vimPlugins.lazydev-nvim
        vimPlugins.lualine-nvim
        vimPlugins.luvit-meta
        vimPlugins.neo-tree-nvim
        vimPlugins.neotest
        vimPlugins.neotest-golang
        vimPlugins.noice-nvim
        vimPlugins.nui-nvim
        vimPlugins.nvim-cmp
        vimPlugins.nvim-dap
        vimPlugins.nvim-dap-go
        vimPlugins.nvim-dap-ui
        vimPlugins.nvim-nio
        # Lazydev is only available in unstable and requires nvim 0.10.0
        vimPlugins.luasnip
        vimPlugins.nui-nvim
        vimPlugins.nvim-lint
        vimPlugins.nvim-lspconfig
        vimPlugins.nvim-notify
        vimPlugins.render-markdown-nvim
        vimPlugins.SchemaStore-nvim
        (vimPlugins.nvim-treesitter.withPlugins (
          # https://github.com/NixOS/nixpkgs/blob/master/pkgs/applications/editors/vim/plugins/nvim-treesitter/generated.nix
          plugins:
          with plugins;
          [
            bash
            c
            css
            dockerfile
            gitattributes
            gitcommit
            gitignore
            go
            gomod
            gosum
            gowork
            graphql
            hcl
            html
            javascript
            lua
            json
            make
            markdown
            markdown_inline
            nix
            proto
            python
            regex
            sql
            terraform
            typescript
            vimdoc
            yaml
          ]
          ++ [ tree-sitter-fga ]
        ))
        # vimPlugins.nvim-treesitter.withAllGrammars
        vimPlugins.nvim-treesitter-context
        vimPlugins.nvim-treesitter-parsers.terraform
        vimPlugins.trouble-nvim
        vimPlugins.nvim-web-devicons
        vimPlugins.persistence-nvim
        vimPlugins.plenary-nvim
        vimPlugins.snacks-nvim
        # vimPlugins.project-nvim
        vimPlugins.telescope-file-browser-nvim
        vimPlugins.telescope-fzf-native-nvim
        vimPlugins.telescope-nvim
        vimPlugins.telescope-project-nvim
        vimPlugins.telescope-ui-select-nvim
        vimPlugins.vim-sleuth
        vimPlugins.which-key-nvim
        # which-key-nvim
      ];
      initLua = ''
        vim.g.nix_packages_path = "${pkgs.vimUtils.packDir config.programs.neovim.finalPackage.passthru.packpathDirs}/pack/myNeovimPackages/start"
        require("config/options")
        require("config/autocmds")
        require("config/lazy")
      '';

    };
  };

  xdg.configFile."nvim/queries/fga".source = "${tree-sitter-fga}/queries";

  home.file.".config/nvim/lua".source =
    config.lib.file.mkOutOfStoreSymlink "${dotfilesDir}/modules/home-manager/neovim/lua";
}
