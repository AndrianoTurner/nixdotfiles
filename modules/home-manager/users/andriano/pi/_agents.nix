let
  routing = import ./_routing.nix;
in
  builtins.mapAttrs (name: role: ''
    ---
    name: ${name}
    description: ${role.description}
    model: ${role.model}
    thinking: ${role.thinking}
    tools: ${builtins.concatStringsSep ", " role.tools}
    systemPromptMode: append
    inheritProjectContext: true
    inheritGlobalContext: false
    inheritSkills: true
    defaultContext: fresh
    async: true
    advertise: true
    allowNestedSubagents: false
    acceptanceRole: ${
      if role.writer
      then "writer"
      else "read-only"
    }
    ---

    ${builtins.readFile ./agents/common.md}

    ${builtins.readFile role.body}
  '')
  routing.roles
