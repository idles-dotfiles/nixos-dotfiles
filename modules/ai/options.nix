{
  config,
  lib,
  pkgs,
  ...
}:
let
  inherit (lib) mkOption mkEnableOption types;
  cfg = config.workstation.ai;

  backends = [
    "cpu"
    "rocm"
    "cuda"
    "vulkan"
  ];

  nullOrInt = types.nullOr types.ints.positive;
in
{
  options.workstation.ai = {
    # ── Shared ────────────────────────────────────────────────────────────
    gpu = {
      backend = mkOption {
        type = types.enum backends;
        default = "rocm";
        description = ''
          Default GPU backend for the AI tools that are built per backend
          (Ollama, ComfyUI, llama.cpp). Each tool's own `acceleration`
          option overrides it.
        '';
      };

      rocmOverrideGfx = mkOption {
        type = types.nullOr types.str;
        default = null;
        example = "11.0.0";
        description = ''
          Sets HSA_OVERRIDE_GFX_VERSION for the AI services and your session,
          so ROCm treats the GPU as the given gfx target. Needed for cards
          ROCm doesn't officially support (e.g. "10.3.0" for RDNA2,
          "11.0.0" for RDNA3). Leave null on supported cards.
        '';
      };

      visibleDevices = mkOption {
        type = types.nullOr types.str;
        default = null;
        example = "0";
        description = ''
          Comma-separated GPU indices the AI services may use. Sets
          ROCR_VISIBLE_DEVICES / HIP_VISIBLE_DEVICES (ROCm) or
          CUDA_VISIBLE_DEVICES (CUDA). Null means every GPU.
        '';
      };

      monitoring.enable = mkEnableOption "nvtop for watching GPU and VRAM load" // {
        default = true;
      };

      environment = mkOption {
        type = types.attrsOf types.str;
        internal = true;
        readOnly = true;
        default =
          lib.optionalAttrs (cfg.gpu.rocmOverrideGfx != null) {
            HSA_OVERRIDE_GFX_VERSION = cfg.gpu.rocmOverrideGfx;
          }
          // lib.optionalAttrs (cfg.gpu.visibleDevices != null) (
            if cfg.gpu.backend == "cuda" then
              { CUDA_VISIBLE_DEVICES = cfg.gpu.visibleDevices; }
            else
              {
                ROCR_VISIBLE_DEVICES = cfg.gpu.visibleDevices;
                HIP_VISIBLE_DEVICES = cfg.gpu.visibleDevices;
              }
          );
        description = "GPU environment variables derived from the `gpu` options, shared by the AI services.";
      };
    };

    # ── Ollama ────────────────────────────────────────────────────────────
    ollama = {
      enable = mkEnableOption "the Ollama LLM server";

      acceleration = mkOption {
        type = types.enum backends;
        default = cfg.gpu.backend;
        defaultText = lib.literalExpression "config.workstation.ai.gpu.backend";
        description = "GPU backend Ollama is built with.";
      };

      host = mkOption {
        type = types.str;
        default = "0.0.0.0";
        description = "Address the Ollama API listens on.";
      };

      port = mkOption {
        type = types.port;
        default = 11434;
        description = "Port the Ollama API listens on.";
      };

      openFirewall = mkEnableOption "opening the Ollama port in the firewall" // {
        default = true;
      };

      models = mkOption {
        type = types.listOf types.str;
        default = [ ];
        example = [
          "qwen3:8b"
          "gemma3:12b"
        ];
        description = "Models to pull automatically when the service starts.";
      };

      syncModels = mkEnableOption ''
        removing any model not listed in `models`, so the installed set
        matches the config exactly
      '';

      modelsDir = mkOption {
        type = types.nullOr types.str;
        default = null;
        example = "/mnt/models/ollama";
        description = "Where model blobs are stored. Null keeps Ollama's default under /var/lib/ollama.";
      };

      keepAlive = mkOption {
        type = types.str;
        default = "5m";
        example = "-1";
        description = ''
          How long a model stays loaded in VRAM after its last request
          (OLLAMA_KEEP_ALIVE). "0" unloads immediately, "-1" keeps forever.
        '';
      };

      contextLength = mkOption {
        type = nullOrInt;
        default = null;
        example = 32768;
        description = "Default context window in tokens (OLLAMA_CONTEXT_LENGTH). Null uses Ollama's default.";
      };

      numParallel = mkOption {
        type = nullOrInt;
        default = null;
        description = "Requests each model serves at once (OLLAMA_NUM_PARALLEL). Each one costs context memory.";
      };

      maxLoadedModels = mkOption {
        type = nullOrInt;
        default = null;
        description = "Models kept loaded at the same time (OLLAMA_MAX_LOADED_MODELS).";
      };

      maxQueue = mkOption {
        type = nullOrInt;
        default = null;
        description = "Requests queued before Ollama answers 503 busy (OLLAMA_MAX_QUEUE).";
      };

      flashAttention = mkEnableOption "flash attention (OLLAMA_FLASH_ATTENTION); lowers memory use at long contexts";

      kvCacheType = mkOption {
        type = types.nullOr (
          types.enum [
            "f16"
            "q8_0"
            "q4_0"
          ]
        );
        default = null;
        description = ''
          Quantization of the K/V cache (OLLAMA_KV_CACHE_TYPE). q8_0 roughly
          halves cache memory with little quality loss. Needs
          `flashAttention`.
        '';
      };

      origins = mkOption {
        type = types.listOf types.str;
        default = [ ];
        example = [
          "http://localhost:*"
          "app://*"
        ];
        description = "Extra browser origins allowed to call the API (OLLAMA_ORIGINS).";
      };

      debug = mkEnableOption "verbose Ollama logging (OLLAMA_DEBUG)";

      environment = mkOption {
        type = types.attrsOf types.str;
        default = { };
        example = {
          OLLAMA_SCHED_SPREAD = "1";
        };
        description = "Extra environment variables for the Ollama service.";
      };
    };

    # ── LM Studio ─────────────────────────────────────────────────────────
    lmstudio = {
      enable = mkEnableOption "LM Studio, a desktop GUI for running local LLMs";

      package = lib.mkPackageOption pkgs "lmstudio" { };

      cli.enable =
        mkEnableOption ''
          the `lms` command line tool, by putting ~/.lmstudio/bin on PATH
          (LM Studio installs `lms` there on first launch)
        ''
        // {
          default = true;
        };

      server = {
        port = mkOption {
          type = types.port;
          default = 1234;
          description = ''
            Port of LM Studio's OpenAI-compatible API server. LM Studio keeps
            this in its own settings (Developer tab); keep the two in step.
            Used for the firewall.
          '';
        };

        openFirewall = mkEnableOption "opening the LM Studio server port, so other machines can use its API";
      };
    };

    # ── Claude ────────────────────────────────────────────────────────────
    claudeCode = {
      enable = mkEnableOption "Claude Code, Anthropic's agentic coding CLI";

      package = lib.mkPackageOption pkgs "claude-code" { };

      desktop.enable = mkEnableOption "the Claude desktop app" // {
        default = true;
      };

      cowork.enable =
        mkEnableOption "the kernel modules and kvm group the Claude desktop Cowork VM needs"
        // {
          default = true;
        };

      model = mkOption {
        type = types.nullOr types.str;
        default = null;
        example = "claude-opus-5-5";
        description = "Default model for Claude Code (ANTHROPIC_MODEL). Null lets Claude Code choose.";
      };

      disableAutoUpdater =
        mkEnableOption ''
          turning off Claude Code's self-updater, since Nix manages the
          version (DISABLE_AUTOUPDATER)
        ''
        // {
          default = true;
        };

      disableTelemetry = mkEnableOption "opting out of Claude Code's usage telemetry (DISABLE_TELEMETRY)";

      disableNonEssentialTraffic = mkEnableOption ''
        turning off all non-essential network traffic: telemetry, error
        reports and update checks (CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC)
      '';

      environment = mkOption {
        type = types.attrsOf types.str;
        default = { };
        example = {
          BASH_DEFAULT_TIMEOUT_MS = "300000";
        };
        description = "Extra environment variables exported to your session for Claude Code.";
      };

      managedSettings = mkOption {
        type = types.attrsOf types.anything;
        default = { };
        example = {
          permissions.deny = [ "Read(./.env)" ];
          includeCoAuthoredBy = false;
        };
        description = ''
          System-wide settings written to /etc/claude-code/managed-settings.json.
          These take precedence over every user and project settings file,
          so use them only for things you always want enforced. Empty means
          the file isn't created.
        '';
      };
    };

    # ── OpenSkydive ───────────────────────────────────────────────────────
    openskydive = {
      enable = mkEnableOption ''
        the OpenSkydive harness, which lets a motor model drive your mouse
        and keyboard from a live screen stream (X11 only)
      '';

      motorUrl = mkOption {
        type = types.str;
        default = "http://127.0.0.1:19891";
        example = "http://10.0.1.20:19891";
        description = "URL of the OpenSkydive motor server (OPENSKYDIVE_MOTOR_URL).";
      };

      display = mkOption {
        type = types.nullOr types.str;
        default = null;
        example = ":99";
        description = "X11 display to control, e.g. a sandbox display. Null uses $DISPLAY.";
      };

      run = {
        maxSeconds = mkOption {
          type = types.numbers.nonnegative;
          default = 120;
          description = "Time limit for `openskydive run`, in seconds. 0 means none.";
        };

        maxSteps = mkOption {
          type = types.ints.unsigned;
          default = 0;
          description = "Step limit for `openskydive run`. 0 means none.";
        };

        countdown = mkOption {
          type = types.numbers.nonnegative;
          default = 3;
          description = "Seconds of warning before the model takes control.";
        };

        idleStop = mkOption {
          type = types.ints.unsigned;
          default = 25;
          description = "Stop after this many consecutive idle steps. 0 means never.";
        };

        dryRun = mkEnableOption "dry runs by default: print what the model would do without moving the mouse or pressing keys";

        keyboard = mkEnableOption "letting the model press keys (off means mouse only)" // {
          default = true;
        };

        humanStop = mkEnableOption "stopping as soon as you move the mouse yourself" // {
          default = true;
        };

        keepGoing = mkEnableOption "continuing after the model reports it is done";

        actionOnly = mkEnableOption "skipping the model's adaptive thinking (faster, less deliberate)";

        trace = mkEnableOption "writing a trace.jsonl for each run" // {
          default = true;
        };

        saveFrames = mkEnableOption "saving every frame sent to the motor (these are screenshots of your screen)";

        runDir = mkOption {
          type = types.nullOr types.str;
          default = null;
          example = "/tmp/openskydive-runs";
          description = "Where traces go. Null uses ./openskydive-runs/<timestamp>.";
        };

        extraArgs = mkOption {
          type = types.listOf types.str;
          default = [ ];
          example = [
            "--hint"
            "Prefer keyboard shortcuts"
          ];
          description = "Extra flags passed to every `openskydive run`.";
        };
      };
    };

    # ── Agent S3 ──────────────────────────────────────────────────────────
    agentS = {
      enable = mkEnableOption ''
        Agent S3, a computer-use agent that drives your desktop with a
        planning model plus a grounding model (UI-TARS) on local or hosted
        endpoints. It sees and controls the X11 display, so use an X11
        session; under Wayland it only reaches XWayland windows
      '';

      logDir = mkOption {
        type = types.str;
        default = "\${XDG_STATE_HOME:-$HOME/.local/state}/agent-s";
        description = "Where Agent S writes its logs. Expanded by the shell at run time.";
      };

      main = {
        provider = mkOption {
          type = types.str;
          default = "ollama";
          description = ''
            Engine for the planning model. "ollama" works for any local
            OpenAI-compatible server that needs no key (Ollama, LM Studio,
            llama-server). Others: openai, anthropic, vllm, open_router,
            gemini, azure, deepseek, qwen.
          '';
        };

        model = mkOption {
          type = types.nullOr types.str;
          default = null;
          example = "huihui-qwen4-35b-a3b-abliterated";
          description = "Planning model. It reads screenshots, so it must accept images.";
        };

        url = mkOption {
          type = types.nullOr types.str;
          default = "http://127.0.0.1:${toString cfg.lmstudio.server.port}/v1";
          defaultText = lib.literalExpression ''"http://127.0.0.1:''${toString config.workstation.ai.lmstudio.server.port}/v1"'';
          description = "OpenAI-compatible base URL of the planning model. Null uses the provider's own default.";
        };

        apiKeyFile = mkOption {
          type = types.nullOr types.str;
          default = null;
          example = "/etc/nixos-secrets/anthropic-api-key";
          description = "File holding the planning model's API key, read at run time. Not needed for local servers.";
        };

        temperature = mkOption {
          type = types.nullOr types.float;
          default = null;
          description = "Fixed sampling temperature for the planning model. Null leaves it to Agent S.";
        };
      };

      grounding = {
        provider = mkOption {
          type = types.str;
          default = "ollama";
          description = "Engine for the grounding model; see `main.provider`.";
        };

        model = mkOption {
          type = types.str;
          default = "ui-tars-1.5-7b";
          description = ''
            Grounding model that turns "click the Save button" into screen
            coordinates. UI-TARS-1.5-7B is the one Agent S is tuned for.
          '';
        };

        url = mkOption {
          type = types.str;
          default = "http://127.0.0.1:${toString cfg.lmstudio.server.port}/v1";
          defaultText = lib.literalExpression ''"http://127.0.0.1:''${toString config.workstation.ai.lmstudio.server.port}/v1"'';
          description = "OpenAI-compatible base URL of the grounding model.";
        };

        apiKeyFile = mkOption {
          type = types.nullOr types.str;
          default = null;
          description = "File holding the grounding model's API key, read at run time. Not needed for local servers.";
        };

        width = mkOption {
          type = types.ints.positive;
          default = 1920;
          description = "Screenshot width the grounding model's coordinates refer to (1920 for UI-TARS-1.5-7B, 1000 for UI-TARS-72B).";
        };

        height = mkOption {
          type = types.ints.positive;
          default = 1080;
          description = "Screenshot height the grounding model's coordinates refer to (1080 for UI-TARS-1.5-7B, 1000 for UI-TARS-72B).";
        };
      };

      maxTrajectoryLength = mkOption {
        type = types.ints.positive;
        default = 8;
        description = "Screenshots kept in the planning model's context.";
      };

      localCodeExecution = mkEnableOption ''
        letting the agent run Python and Bash it writes, directly on this
        machine (--enable_local_env). Dangerous
      '';

      extraArgs = mkOption {
        type = types.listOf types.str;
        default = [ ];
        description = "Extra flags passed to every `agent_s` run.";
      };
    };

    # ── ComfyUI ───────────────────────────────────────────────────────────
    comfyui = {
      enable = mkEnableOption "ComfyUI, a node-based image and video generation server";

      acceleration = mkOption {
        type = types.enum [
          "cpu"
          "rocm"
        ];
        default = if cfg.gpu.backend == "rocm" then "rocm" else "cpu";
        defaultText = lib.literalMD "`rocm` when `gpu.backend` is rocm, otherwise `cpu`";
        description = "GPU backend ComfyUI's PyTorch is built with.";
      };

      port = mkOption {
        type = types.port;
        default = 8188;
        description = "Port the web UI listens on (localhost only).";
      };

      extraArgs = mkOption {
        type = types.listOf types.str;
        default = [ ];
        example = [ "--disable-dynamic-vram" ];
        description = "Extra command line flags for ComfyUI; see `comfyui --help`.";
      };
    };

    # ── llama.cpp ─────────────────────────────────────────────────────────
    llamaCpp = {
      enable = mkEnableOption "llama.cpp's command line tools (llama-cli, llama-server, llama-bench, …)";

      acceleration = mkOption {
        type = types.enum backends;
        default = cfg.gpu.backend;
        defaultText = lib.literalExpression "config.workstation.ai.gpu.backend";
        description = "GPU backend llama.cpp is built with.";
      };

      server = {
        enable = mkEnableOption "llama-server as a system service";

        model = mkOption {
          type = types.nullOr types.str;
          default = null;
          example = "/var/lib/models/Qwen3-8B-Q4_K_M.gguf";
          description = "GGUF file to serve. The service can't read /home, so keep it elsewhere.";
        };

        host = mkOption {
          type = types.str;
          default = "127.0.0.1";
          description = "Address llama-server listens on.";
        };

        port = mkOption {
          type = types.port;
          default = 8081;
          description = "Port llama-server listens on.";
        };

        contextSize = mkOption {
          type = nullOrInt;
          default = null;
          example = 32768;
          description = "Context window in tokens (--ctx-size). Null uses the model's default.";
        };

        gpuLayers = mkOption {
          type = types.nullOr types.ints.unsigned;
          default = 999;
          description = "Layers offloaded to the GPU (--n-gpu-layers). 999 means all; null leaves it to llama.cpp.";
        };

        flashAttention = mkEnableOption "flash attention (--flash-attn on)";

        openFirewall = mkEnableOption "opening the llama-server port in the firewall";

        settings = mkOption {
          type = types.attrsOf types.anything;
          default = { };
          example = {
            temp = 0.6;
            top-k = 20;
          };
          description = "Extra llama-server flags, as `services.llama-cpp.settings`.";
        };
      };
    };

    # ── Hugging Face ──────────────────────────────────────────────────────
    huggingface = {
      cli.enable = mkEnableOption "the `hf` Hugging Face CLI for downloading models";

      home = mkOption {
        type = types.nullOr types.str;
        default = null;
        example = "/mnt/models/huggingface";
        description = "Where Hugging Face caches models and tokens (HF_HOME). Null keeps ~/.cache/huggingface.";
      };

      offline = mkEnableOption "offline mode, so Hugging Face libraries only use what is already cached (HF_HUB_OFFLINE)";

      disableTelemetry =
        mkEnableOption "opting out of Hugging Face library telemetry (HF_HUB_DISABLE_TELEMETRY)"
        // {
          default = true;
        };
    };

    # ── Other CLI tools ───────────────────────────────────────────────────
    tools = {
      aichat.enable = mkEnableOption "aichat, an all-in-one chat CLI for local and hosted models";
      aider.enable = mkEnableOption "aider, AI pair programming in your terminal";
      codex.enable = mkEnableOption "OpenAI's Codex CLI";
      opencode.enable = mkEnableOption "opencode, a terminal coding agent that works with local models";
      mods.enable = mkEnableOption "mods, which pipes command output through an LLM";
    };
  };
}
