{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.workstation.ollama;

  packages = {
    cpu = pkgs.ollama;
    rocm = pkgs.ollama-rocm;
    cuda = pkgs.ollama-cuda;
    vulkan = pkgs.ollama-vulkan;
  };
in
{
  options.workstation.ollama = {
    enable = lib.mkEnableOption "the Ollama LLM server";

    acceleration = lib.mkOption {
      type = lib.types.enum (builtins.attrNames packages);
      default = "rocm";
      description = "GPU backend Ollama is built with.";
    };

    host = lib.mkOption {
      type = lib.types.str;
      default = "0.0.0.0";
      description = "Address the Ollama API listens on.";
    };

    port = lib.mkOption {
      type = lib.types.port;
      default = 11434;
      description = "Port the Ollama API listens on.";
    };

    openFirewall = lib.mkEnableOption "opening the Ollama port in the firewall" // {
      default = true;
    };
  };

  config = lib.mkIf cfg.enable {
    services.ollama = {
      enable = true;
      inherit (cfg) host port;
      package = packages.${cfg.acceleration};
    };

    networking.firewall.allowedTCPPorts = lib.mkIf cfg.openFirewall [ cfg.port ];

    # Watch GPU load while models run
    environment.systemPackages = [ pkgs.nvtop ];
  };
}
