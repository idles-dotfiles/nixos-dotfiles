{
  config,
  lib,
  pkgs,
  ...
}:
let
  ai = config.workstation.ai;
  cfg = ai.ollama;

  packages = {
    cpu = pkgs.ollama;
    rocm = pkgs.ollama-rocm;
    cuda = pkgs.ollama-cuda;
    vulkan = pkgs.ollama-vulkan;
  };

  optInt = name: value: lib.optionalAttrs (value != null) { ${name} = toString value; };
in
{
  config = lib.mkIf cfg.enable {
    assertions = [
      {
        assertion = cfg.kvCacheType == null || cfg.kvCacheType == "f16" || cfg.flashAttention;
        message = "workstation.ai.ollama.kvCacheType = \"${toString cfg.kvCacheType}\" needs workstation.ai.ollama.flashAttention = true.";
      }
    ];

    services.ollama = {
      enable = true;
      inherit (cfg)
        host
        port
        openFirewall
        syncModels
        ;
      package = packages.${cfg.acceleration};
      loadModels = cfg.models;
      rocmOverrideGfx = ai.gpu.rocmOverrideGfx;

      environmentVariables =
        (removeAttrs ai.gpu.environment [ "HSA_OVERRIDE_GFX_VERSION" ])
        // {
          OLLAMA_KEEP_ALIVE = cfg.keepAlive;
        }
        // optInt "OLLAMA_CONTEXT_LENGTH" cfg.contextLength
        // optInt "OLLAMA_NUM_PARALLEL" cfg.numParallel
        // optInt "OLLAMA_MAX_LOADED_MODELS" cfg.maxLoadedModels
        // optInt "OLLAMA_MAX_QUEUE" cfg.maxQueue
        // lib.optionalAttrs cfg.flashAttention { OLLAMA_FLASH_ATTENTION = "1"; }
        // lib.optionalAttrs (cfg.kvCacheType != null) { OLLAMA_KV_CACHE_TYPE = cfg.kvCacheType; }
        // lib.optionalAttrs (cfg.origins != [ ]) { OLLAMA_ORIGINS = lib.concatStringsSep "," cfg.origins; }
        // lib.optionalAttrs cfg.debug { OLLAMA_DEBUG = "1"; }
        // cfg.environment;
    }
    // lib.optionalAttrs (cfg.modelsDir != null) { inherit (cfg) modelsDir; };
  };
}
