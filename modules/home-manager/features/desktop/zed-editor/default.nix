{pkgs, ...}: {
  imports = [
    ./bindings.nix
    ./settings/appearance.nix
    ./settings/languages.nix
    ./settings/lsp.nix
    ./settings/llm.nix
  ];
  home.packages = [
    pkgs.nil
    pkgs.tinymist
    pkgs.dotnet-sdk_8
    pkgs.csharp-ls
  ];

  programs.zed-editor = {
    enable = true;
    mutableUserDebug = false;
    mutableUserSettings = false;
    mutableUserKeymaps = false;
    mutableUserTasks = false;
    userSettings.restore_on_startup = "empty_tab";

    extensions = [
      "ansible"
      "html"
      "toml"
      "dockerfile"
      "terraform"
      "nix"
      "docker-compose"
      "rose-pine-theme"
      "typst"
      "git-firefly"
      "sql"
      "latex"
      "typespec"
      "proto"
      "just"
    ];
  };
}
