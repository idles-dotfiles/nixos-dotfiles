{
  config,
  lib,
  pkgs,
  ...
}:
let
  ai = config.workstation.ai;
  cfg = ai.llamaCpp;
  server = cfg.server;

  packages = {
    cpu = pkgs.llama-cpp;
    rocm = pkgs.llama-cpp-rocm;
    vulkan = pkgs.llama-cpp-vulkan;
    cuda = pkgs.llama-cpp.override { cudaSupport = true; };
  };
  package = packages.${cfg.acceleration};
in
{
  config = lib.mkIf cfg.enable {
    assertions = [
      {
        assertion = !server.enable || server.model != null || server.settings ? models-dir;
        message = "workstation.ai.llamaCpp.server needs a model: set server.model (or server.settings.models-dir).";
      }
    ];

    environment.systemPackages = [ package ];

    services.llama-cpp = lib.mkIf server.enable {
      enable = true;
      inherit package;
      inherit (server) openFirewall;
      settings = {
        inherit (server) host port;
      }
      // lib.optionalAttrs (server.model != null) { inherit (server) model; }
      // lib.optionalAttrs (server.contextSize != null) { ctx-size = server.contextSize; }
      // lib.optionalAttrs (server.gpuLayers != null) { n-gpu-layers = server.gpuLayers; }
      // lib.optionalAttrs server.flashAttention { flash-attn = "on"; }
      // server.settings;
    };

    systemd.services.llama-cpp = lib.mkIf server.enable {
      environment = ai.gpu.environment;
      # DynamicUser: join the groups that own /dev/kfd and /dev/dri
      serviceConfig.SupplementaryGroups = [
        "render"
        "video"
      ];
    };
  };
}
