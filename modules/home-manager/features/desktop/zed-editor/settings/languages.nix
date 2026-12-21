{pkgs, ...}: {
  programs.zed-editor.userSettings.languages = {
    Python = {
      language_servers = [
        "ruff"
        "basedpyright"
      ];
    };

    "C#" = {
      language_servers = ["csharp-ls"];
      format_on_save = "on";
    };

    Nix = {
      formatter.external = {
        command = "${pkgs.alejandra}/bin/alejandra";
        arguments = ["--quiet"];
      };
      format_on_save = "on";
      language_servers = ["nil"];
    };
  };
}
