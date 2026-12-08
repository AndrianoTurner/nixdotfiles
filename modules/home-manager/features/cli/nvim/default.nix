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

    extraPackages = with pkgs; [
      lua-language-server
      nil
      nixfmt
      rust-analyzer
      rustfmt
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
