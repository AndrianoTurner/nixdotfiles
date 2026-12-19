let
  common = ./agents/common.md;
  roles = {
    scout = {
      model = "opencode-go/deepseek-v4.1-flash";
      thinking = "low";
      description = "Read-only bounded reconnaissance and evidence handoff";
      tools = ["read" "grep" "find" "ls" "contact_supervisor"];
      body = ./agents/scout.md;
      writer = false;
    };
    worker = {
      model = "opencode-go/deepseek-v4.1-flash";
      thinking = "low";
      description = "Routine scoped implementation";
      tools = ["read" "grep" "find" "ls" "bash" "edit" "write" "contact_supervisor"];
      body = ./agents/worker.md;
      writer = true;
    };
    specialist = {
      model = "openai-codex/gpt-6-luna";
      thinking = "medium";
      description = "Difficult or correctness-sensitive implementation";
      tools = ["read" "grep" "find" "ls" "bash" "edit" "write" "contact_supervisor"];
      body = ./agents/worker.md;
      writer = true;
    };
    architect = {
      model = "openai-codex/gpt-6.3-astra";
      thinking = "medium";
      description = "Read-only architecture and design analysis";
      tools = ["read" "grep" "find" "ls" "contact_supervisor"];
      body = ./agents/architect.md;
      writer = false;
    };
    reviewer = {
      model = "openai-codex/gpt-6.3-astra";
      thinking = "medium";
      description = "Independent read-only review of a stable final diff";
      tools = ["read" "grep" "find" "ls" "contact_supervisor"];
      body = ./agents/reviewer.md;
      writer = false;
    };
    verifier = {
      model = "openai-codex/gpt-6-luna";
      thinking = "medium";
      description = "Independently assess each original acceptance criterion";
      tools = ["read" "grep" "find" "ls" "contact_supervisor"];
      body = ./agents/verifier.md;
      writer = false;
    };
    checker = {
      model = "opencode-go/deepseek-v4.1-flash";
      thinking = "low";
      description = "Run prescribed non-auto-fix checks on a stable change";
      tools = ["read" "grep" "find" "ls" "bash" "contact_supervisor"];
      body = ./agents/checker.md;
      writer = false;
    };
  };

  implementationModels = [
    "opencode-go/deepseek-v4.1-flash"
    "openai-codex/gpt-6-luna"
  ];
  policyRole = name: role: {
    identity = name;
    inherit (role) model thinking description tools writer;
    prompt = builtins.readFile common + "\n\n" + builtins.readFile role.body;
  };
in {
  inherit roles implementationModels;
  policy = {
    version = 1;
    inherit implementationModels;
    roles = builtins.mapAttrs policyRole roles;
  };
}
