{
  config,
  inputs,
  pkgs,
  ...
}: {
  imports = [
    inputs.niri.homeModules.config
    inputs.zen-browser.homeModules.default
    inputs.noctalia.homeModules.default
    inputs.luciole.homeModules.default
    inputs.stylix.homeModules.stylix
    ./font.nix
    ./pavucontrol.nix
    ./playerctl.nix
    ./alacritty.nix
    ./niri
    ./zen-browser.nix
    ./vicinae.nix
    ./noctalia.nix
    ./luciole.nix
    ./zed-editor
    ./telegram.nix
    ./freecad.nix
    ./kdeconnect.nix
  ];

  stylix = {
    enable = true;
    autoEnable = false;
    polarity = "dark";
    base16Scheme = "${inputs.stylix.inputs.tinted-schemes}/base16/rose-pine.yaml";

    targets = {
      alacritty = {
        enable = true;
        fonts.enable = false;
        opacity.enable = false;
      };
      bat.enable = true;
      gtk = {
        enable = true;
        fonts.enable = false;
      };
      qt = {
        enable = true;
        fonts.enable = false;
      };
      tmux.enable = true;
      yazi.enable = true;
      zen-browser = {
        enable = true;
        fonts.enable = false;
        profileNames = [config.home.username];
      };
    };
  };

  # GUI password prompt for polkit actions (run0, pkexec) on Wayland.
  services.polkit-gnome.enable = true;

  xdg = {
    mimeApps = {
      enable = true;

      defaultApplications = {
        "inode/directory" = ["dev.noctalia.luciole.desktop"];
        "image/jpeg" = ["swayimg.desktop"];
        "image/png" = ["swayimg.desktop"];
        "image/webp" = ["swayimg.desktop"];
      };

      associations.added = {
        "inode/directory" = ["dev.noctalia.luciole.desktop" "yazi.desktop"];
      };
    };
    mime.enable = true;

    terminal-exec = {
      enable = true;

      settings = {
        default = [
          "alacritty.desktop"
        ];
      };
    };

    portal = {
      xdgOpenUsePortal = true;
      enable = true;
      extraPortals = [pkgs.xdg-desktop-portal-gnome]; # or whatever you use
      config = {
        niri = {
          default = [
            "gnome"
            "gtk"
          ];
        };
        common = {
          default = ["gtk"];
        };
      };
    };
  };

  home.packages = with pkgs; [
    wf-recorder
    wl-clipboard
    swayimg
    typst
  ];
}
