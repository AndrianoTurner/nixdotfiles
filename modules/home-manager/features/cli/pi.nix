{
  config,
  inputs,
  pkgs,
  ...
}: let
  agentDir = "${config.home.homeDirectory}/.pi/agent";
  proxy = "http://localhost:2080";
  greatRussian = pkgs.fetchFromGitHub {
    owner = "frolin";
    repo = "great-russian-skill";
    rev = "c9ba8661768927c21b7ba5608e63dce832c568b5";
    hash = "sha256-w1XtzXXxj5x/7JEEtPbnpAjMpRCID6sKTZjxDo96kUI=";
  };
  humanizerRu = pkgs.fetchFromGitHub {
    owner = "ilyautov";
    repo = "humanizer-ru";
    rev = "8441bb18b185041df7c79d28384b78809d3727fe";
    hash = "sha256-V28kBJXny4wE3LF9pOt5rcChCjOPyO+4nUyfL9oOaLs=";
  };
  humanizer = pkgs.fetchFromGitHub {
    owner = "blader";
    repo = "humanizer";
    rev = "a32f24407364c74c812b43c15926d638bee1e072";
    hash = "sha256-QlDk018RSGwHeLbPGQXSvtFpQTSsD+3pEVdaigTb3zQ=";
  };
  rustSkills = pkgs.fetchFromGitHub {
    owner = "leonardomso";
    repo = "rust-skills";
    rev = "fd2a861ab0406a4ac536a55274d14ea6fd1ca9c9";
    hash = "sha256-B6E8JP78/wDdJYHp1l5cpEgxRuCzAhOhUtst4pueMw0=";
  };
in {
  imports = [
    inputs.pi.homeModules.default
    inputs.hunk.homeManagerModules.default
  ];

  config = {
    programs.hunk = {
      enable = true;
      settings = {
        mode = "split";
        line_numbers = true;
      };
    };

    home.file = {
      ".pi/agent/extensions/herdr-agent-state.ts".source = "${inputs.herdr}/src/integration/assets/pi/herdr-agent-state.ts";
    };
    programs.pi.coding-agent = {
      enable = true;

      settings = {
        defaultProvider = "openai-codex";
        defaultModel = "gpt-6.3-astra";
        defaultThinkingLevel = "medium";
        defaultProjectTrust = "ask";
        enableInstallTelemetry = false;
        enableAnalytics = false;
        quietStartup = false;
        theme = "system";

        packages = [
          "npm:pi-web-access@0.49.0"
          "npm:pi-agent-browser-native@0.9.92"
          "npm:@juicesharp/rpiv-todo@2.16.0"
          "npm:@juicesharp/rpiv-ask-user-question@2.16.0"
          "npm:billion-context@0.1.219"
          "git:github.com/monadix/pi-universal-usage@52aed97d5c6c406aa45e09bbe235b866f8848677"
          "npm:@narumitw/pi-btw@0.68.1"
          "npm:pi-subagents@0.91.0"
          "npm:@plannotator/pi-extension@0.29.51"
          "npm:@dietrichgebert/ponytail@5.4.0"
          "npm:pi-cliproxyapi-provider@0.17.0"
          "npm:rea-agents@7.2.0"
          "npm:modern-web-guidance@1.0.5"
        ];

        compaction = {
          enabled = true;
          reserveTokens = 16384;
          keepRecentTokens = 20000;
        };

        retry = {
          enabled = true;
          maxRetries = 8;
          baseDelayMs = 2000;
          maxAgentDelayMs = 30000;
          provider = {
            timeoutMs = 3600000;
            maxRetries = 0;
            maxRetryDelayMs = 60000;
          };
        };
      };

      skills = [
        # Vendored from github.com/JuliusBrussee/caveman @ 2fd153c
        # (skills/caveman/SKILL.md, MIT). Terse-prose mode, pairs with ponytail.
        ./pi-skills/caveman
        ./pi-skills/gitlab
        greatRussian
        "${humanizerRu}/skills/humanizer-ru"
        humanizer
        rustSkills
      ];

      environment = {
        PI_CODING_AGENT_DIR.value = agentDir;
        PI_SKIP_VERSION_CHECK.value = "1";
        PI_TELEMETRY.value = "0";
        PLANNOTATOR_BROWSER.value = "${pkgs.xdg-utils}/bin/xdg-open";
        AGENT_BROWSER_EXECUTABLE_PATH.value = "${pkgs.chromium}/bin/chromium";
        JAVA_HOME.value = "${pkgs.jdk21}/lib/openjdk";
        REA_JADX_MCP_JAR.value = "${config.home.homeDirectory}/.local/share/rea/android/jadx-headless-mcp-0.7.1-all.jar";
        # Extensions calling bare globalThis.fetch (usage monitors' chatgpt.com
        # wham/usage) bypass bili's patch; undici ignores http(s)_proxy unless
        # the flag is set, and chatgpt.com direct answers a geo-block 403.
        NODE_USE_ENV_PROXY.value = "1";
        NO_PROXY.value = "localhost,127.0.0.1,::1,172.16.20.91";
      };
    };

    xdg.configFile."billion-context/billion-context.json".text = builtins.toJSON {
      host = "127.0.0.1";
      # Keep package updates under Pi's package manager and retain pi-subagents.
      autoUpdate = false;
      advisoryCheck = false;
      pi.subagents = false;
      # Inline posture re-wraps globalThis.fetch alongside pi-web-access
      # (#1158/#1662) and every model request dies as "Connection error."
      # (seen 2026-11-10: cpa and deepseek both, 0 tokens, ~620ms).
      pi.inline = false;
      # Providers default to direct egress; only explicitly routed hosts use
      # Throne (localhost:2080). bili strips http(s)_proxy from its own proxy
      # child, so name it on each route that needs it.
      proxy = "";
      upstreamProxyMode = "direct";
      # The cpa (cliproxyapi) is on the private mesh; Throne cannot reach it and
      # drops the connection (bili "proxy-reset" -> pi 502 acp-proxy failure).
      providers."http://172.16.20.91:8317".proxy = "";
      providers."https://api.deepseek.com".proxy = "";
      providers."https://opencode.ai".proxy = "";
      # OpenAI needs Throne: chatgpt.com answers a geo-block 403 HTML page
      # otherwise, which bili reports as "Responses exchange ended without a
      # terminal event".
      providers."https://api.openai.com".proxy = proxy;
      providers."https://chatgpt.com".proxy = proxy;
    };

    home.packages = with pkgs; [
      nodejs_24
      jdk21
      # Runtime dependencies for the humanizer-ru scanner.
      (python3.withPackages (ps: [ps.razdel ps.pymorphy3]))
      gnumake
      stdenv.cc
      git
      gh
      glab
      ripgrep
      fd
      jq
      curl
      wget
      patch
      diffutils
      ffmpeg
      yt-dlp
      chromium
      agent-browser-bin
    ];
  };
}
