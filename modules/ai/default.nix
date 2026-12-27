# Local and hosted AI tooling. Everything lives under `workstation.ai.*`
# (see options.nix) and stays off until enabled.
{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.workstation.ai;
  user = config.workstation.core.user.name;

  anyGpuTool = cfg.ollama.enable || cfg.lmstudio.enable || cfg.comfyui.enable || cfg.llamaCpp.enable;
in
{
  imports = [
    ./options.nix
    ./ollama.nix
    ./lmstudio.nix
    ./claude-code.nix
    ./openskydive.nix
    ./agent-s.nix
    ./comfyui.nix
    ./llama-cpp.nix
  ];

  config = lib.mkMerge [
    (lib.mkIf anyGpuTool {
      hardware.graphics.enable = lib.mkDefault true;

      # /dev/kfd and /dev/dri, for running GPU workloads as yourself
      users.users.${user}.extraGroups = [
        "render"
        "video"
      ];

      environment.systemPackages = lib.optional cfg.gpu.monitoring.enable pkgs.nvtop;

      # So tools run by hand (llama.cpp, Python, …) see the same GPU setup as the services
      environment.sessionVariables = cfg.gpu.environment;
    })

    {
      environment.systemPackages =
        lib.optional cfg.huggingface.cli.enable pkgs.python3Packages.huggingface-hub
        ++ lib.optional cfg.tools.aichat.enable pkgs.aichat
        ++ lib.optional cfg.tools.aider.enable pkgs.aider-chat
        ++ lib.optional cfg.tools.codex.enable pkgs.codex
        ++ lib.optional cfg.tools.opencode.enable pkgs.opencode
        ++ lib.optional cfg.tools.mods.enable pkgs.mods;

      environment.sessionVariables =
        lib.optionalAttrs (cfg.huggingface.home != null) { HF_HOME = cfg.huggingface.home; }
        // lib.optionalAttrs cfg.huggingface.offline { HF_HUB_OFFLINE = "1"; }
        // lib.optionalAttrs cfg.huggingface.disableTelemetry { HF_HUB_DISABLE_TELEMETRY = "1"; };
    }
  ];
}
