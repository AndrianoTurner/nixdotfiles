{
  inputs,
  pkgs,
  ...
}: {
  imports = [inputs.lazyvim-nix.homeManagerModules.default];

  programs.lazyvim = {
    enable = true;

    extras.lang = {
      nix.enable = true;
      rust.enable = true;
      toml.enable = true;
      typst.enable = true;
    };

    plugins.colorscheme = ''
      return {
        {
          dir = "${pkgs.unstablePkgs.vimPlugins.rose-pine}",
          name = "rose-pine",
          opts = { variant = "main" },
        },
        {
          "LazyVim/LazyVim",
          opts = { colorscheme = "rose-pine" },
        },
      }
    '';

    extraPackages = with pkgs; [
      lua-language-server
      nil
      nixfmt
      rust-analyzer
      rustfmt
      statix
      stylua
      taplo
      typst
      unstablePkgs.tinymist
      wl-clipboard
    ];
  };

  programs.neovim = {
    defaultEditor = true;
    viAlias = true;
    vimAlias = true;
  };
}
