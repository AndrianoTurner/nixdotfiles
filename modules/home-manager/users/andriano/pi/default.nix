{
  config,
  lib,
  pkgs,
  ...
}: let
  json = pkgs.formats.json {};

  gsdModels = pkgs.runCommand "gsd-models.json" {} ''
    ${pkgs.nodejs_24}/bin/node --input-type=module > "$out" <<'JS'
    import { MODELS as pi } from '${config.programs.pi.coding-agent.package}/lib/node_modules/@earendil-works/pi-ai/dist/models.generated.js';
    import { MODELS as gsd } from '${pkgs.gsd-pi}/lib/node_modules/@opengsd/gsd-pi/packages/pi-ai/dist/models.generated.js';

    const provider = 'openai-codex';
    const models = Object.values(pi[provider]).filter(model => !(model.id in gsd[provider]));
    const providers = {};
    if (models.length) {
      const { api, baseUrl } = models[0];
      providers[provider] = { api, baseUrl, models };
    }
    console.log(JSON.stringify({ providers }));
    JS
  '';

  # Read Context7's API key at connect time so it never lands in the store.
  mcpConfig = json.generate "pi-mcp.json" {
    mcpServers.context7 = {
      url = "https://mcp.context7.com/mcp";
      headers.CONTEXT7_API_KEY = "!cat ${config.sops.secrets."context7-api-key".path}";
      exposure = "direct";
      description = "Context7: current, version-specific library documentation lookup";
    };
    mcpServers.freecad = {
      command = "${pkgs.freecad-mcp}/bin/freecad-mcp";
      exposure = "deferred";
      description = "FreeCAD: edit the open FreeCAD document, run scripts, FEM analysis (needs FreeCAD open with its MCP addon RPC server started)";
    };
    mcpServers.rea = {
      command = "${pkgs.nodejs_24}/bin/node";
      args = [
        "${config.home.homeDirectory}/.pi/agent/npm/node_modules/rea-agents/scripts/rea.mjs"
        "mcp"
      ];
      exposure = "deferred";
      description = "REA: local reverse engineering of binaries, JavaScript/Electron apps and .NET assemblies";
    };
  };

  plannotatorConfig = json.generate "plannotator.json" {
    executionMode = "external";
  };

  subagentConfig = json.generate "pi-subagent-config.json" {
    maxActiveAsyncRunsPerSession = 4;
    timeoutMs = 3600000;
    toolDescriptionMode = "compact";
  };
in {
  programs.pi.coding-agent.settings = {
    extensions = ["+builtin:mcp"];
  };

  home.file =
    (lib.mapAttrs' (name: text: lib.nameValuePair ".pi/agent/agents/${name}.md" {inherit text;}) (import ./_agents.nix))
    // {
      ".gsd/agent/models.json".source = gsdModels;

      # Read-only store symlink: `pi mcp add` writes will fail, edit here.
      ".pi/agent/mcp.json".source = mcpConfig;

      ".pi/agent/APPEND_SYSTEM.md".source =
        ./APPEND_SYSTEM.md;

      ".pi/agent/AGENTS.md".source = ./AGENTS.md;

      ".pi/agent/extensions/plannotator-handoff.ts".source =
        ./extensions/plannotator-handoff.ts;

      ".pi/agent/plannotator.json".source =
        plannotatorConfig;

      ".pi/agent/extensions/subagent/config.json".source =
        subagentConfig;
    };
}
