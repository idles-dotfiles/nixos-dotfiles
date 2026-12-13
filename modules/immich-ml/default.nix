{ config, lib, ... }:
let
  cfg = config.workstation.immich-ml;
in
{
  options.workstation.immich-ml = {
    enable = lib.mkEnableOption "Immich remote machine learning (ROCm) in a container";

    version = lib.mkOption {
      type = lib.types.str;
      default = "release";
      example = "v2.3.1";
      description = ''
        Image tag of immich-machine-learning. Pin this to the same version the
        Immich server runs; mismatched versions can cause bugs.
      '';
    };

    port = lib.mkOption {
      type = lib.types.port;
      default = 3003;
      description = "Port the machine learning API listens on.";
    };

    allowedSources = lib.mkOption {
      type = lib.types.listOf lib.types.str;
      default = [ ];
      example = [ "10.0.1.18" ];
      description = "IPv4 addresses allowed to reach the ML port; all other traffic to it is dropped.";
    };

    modelTTL = lib.mkOption {
      type = lib.types.ints.unsigned;
      default = 300;
      description = "Seconds of inactivity before models are unloaded from VRAM.";
    };

    hsaOverrideGfxVersion = lib.mkOption {
      type = lib.types.nullOr lib.types.str;
      default = null;
      example = "11.0.0";
      description = "Set HSA_OVERRIDE_GFX_VERSION, only if the container logs say the GPU isn't supported.";
    };
  };

  config = lib.mkIf cfg.enable {
    hardware.amdgpu.initrd.enable = true;
    hardware.graphics.enable = lib.mkDefault true;

    # Uses whatever oci-containers backend is set (Docker, via workstation.virtualization.docker)
    virtualisation.oci-containers.containers.immich-machine-learning = {
      image = "ghcr.io/immich-app/immich-machine-learning:${cfg.version}-rocm";
      autoStart = true;
      volumes = [ "immich-ml-cache:/cache" ];
      environment = {
        MACHINE_LEARNING_MODEL_TTL = toString cfg.modelTTL;
        IMMICH_PORT = toString cfg.port;
      }
      // lib.optionalAttrs (cfg.hsaOverrideGfxVersion != null) {
        HSA_OVERRIDE_GFX_VERSION = cfg.hsaOverrideGfxVersion;
      };
      extraOptions = [
        # Host networking so the NixOS firewall below actually governs the port;
        # Docker-published ports (-p) bypass the host's input chain.
        "--network=host"
        "--device=/dev/kfd"
        "--device=/dev/dri"
        "--group-add=video"
        "--group-add=render"
      ];
    };

    # This config uses nftables, so extraInputRules rather than iptables extraCommands.
    networking.firewall.extraInputRules = lib.concatMapStrings (
      src: "ip saddr ${src} tcp dport ${toString cfg.port} accept\n"
    ) cfg.allowedSources;
  };
}
