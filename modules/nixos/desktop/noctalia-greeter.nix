{
  inputs,
  pkgs,
  ...
}: let
  cursor = import ../../desktop-cursor.nix {inherit pkgs;};
in {
  imports = [inputs.noctalia-greeter.nixosModules.default];

  services.displayManager.noctalia-greeter = {
    enable = true;
    greeter-args = "--session niri";
    passwordless-sync-users = ["andriano"];

    settings = {
      cursor = {
        inherit (cursor) name size;
        path = "${cursor.package}/share/icons";
      };

      appearance = {
        scheme = "Rosé Pine";
        hide_logo = true;
      };

      keyboard = {
        layout = "us,ru";
        variant = ",";
        options = "grp:alt_shift_toggle";
      };
    };
  };
}
