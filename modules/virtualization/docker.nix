{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.workstation.virtualization;
in
{
  config = lib.mkMerge [
    (lib.mkIf cfg.docker.enable {
      virtualisation = {
        oci-containers.backend = "docker";
        docker = {
          enable = true;
          autoPrune.enable = true;
        };
      };

      users.users.${cfg.user}.extraGroups = [
        "docker"
      ];
    })

    (lib.mkIf cfg.docker.packages.enable {
      environment.systemPackages = with pkgs; [
        docker-compose
        docker-buildx
      ];
    })
  ];
}
