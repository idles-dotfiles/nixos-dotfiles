{
  config,
  lib,
  pkgs,
  ...
}:
let
  ai = config.workstation.ai;
  cfg = ai.comfyui;

  packages = {
    cpu = pkgs.comfyui;
    # cache.nixos.org has this prebuilt; nixpkgs.config.rocmSupport would
    # instead switch every package on the system to its ROCm variant.
    rocm = pkgs.pkgsRocm.comfyui;
  };
in
{
  config = lib.mkIf cfg.enable {
    services.comfyui = {
      enable = true;
      package = packages.${cfg.acceleration};
      inherit (cfg) port extraArgs;
    };

    systemd.services.comfyui = {
      environment = ai.gpu.environment;
      serviceConfig = {
        # /dev/kfd and /dev/dri access
        SupplementaryGroups = [
          "render"
          "video"
        ];
        # Let the comfyui group manage /var/lib/comfyui, so models can be dropped
        # in and outputs opened without sudo.
        StateDirectoryMode = lib.mkForce "0770";
        UMask = "0002";
      };
    };

    users.users.${config.workstation.core.user.name}.extraGroups = [ "comfyui" ];
  };
}
