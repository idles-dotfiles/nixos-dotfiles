{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.workstation.comfyui;

  packages = {
    cpu = pkgs.comfyui;
    # cache.nixos.org has this prebuilt; nixpkgs.config.rocmSupport would
    # instead switch every package on the system to its ROCm variant.
    rocm = pkgs.pkgsRocm.comfyui;
  };
in
{
  options.workstation.comfyui = {
    enable = lib.mkEnableOption "ComfyUI, a node-based image and video generation server";

    acceleration = lib.mkOption {
      type = lib.types.enum (builtins.attrNames packages);
      default = "rocm";
      description = "GPU backend ComfyUI's PyTorch is built with.";
    };

    port = lib.mkOption {
      type = lib.types.port;
      default = 8188;
      description = "Port the web UI listens on (localhost only).";
    };

    extraArgs = lib.mkOption {
      type = lib.types.listOf lib.types.str;
      default = [ ];
      example = [ "--disable-dynamic-vram" ];
      description = "Extra command line flags for ComfyUI; see `comfyui --help`.";
    };
  };

  config = lib.mkIf cfg.enable {
    services.comfyui = {
      enable = true;
      package = packages.${cfg.acceleration};
      inherit (cfg) port extraArgs;
    };

    systemd.services.comfyui.serviceConfig = {
      # /dev/kfd and /dev/dri access
      SupplementaryGroups = [
        "render"
        "video"
      ];
      # Let the comfyui group manage /var/lib/comfyui, so models can be dropped
      # in and outputs opened without sudo. Setgid keeps new files in the group.
      StateDirectoryMode = lib.mkForce "2770";
      UMask = "0002";
    };

    users.users.${config.workstation.core.user.name}.extraGroups = [ "comfyui" ];
  };
}
