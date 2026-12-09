{ config, lib, ... }:
let
  cfg = config.workstation.sunshine;
  user = config.workstation.core.user.name;
in
{
  options.workstation.sunshine = {
    enable = lib.mkEnableOption "the Sunshine game streaming host";

    autoStart = lib.mkEnableOption "starting Sunshine with the graphical session" // {
      default = true;
    };

    capSysAdmin = lib.mkEnableOption "CAP_SYS_ADMIN for Sunshine (needed for KMS capture)" // {
      default = true;
    };

    openFirewall = lib.mkEnableOption "opening Sunshine's ports in the firewall" // {
      default = true;
    };
  };

  config = lib.mkIf cfg.enable {
    services.sunshine = {
      enable = true;
      inherit (cfg) autoStart capSysAdmin openFirewall;
    };

    # Required for gamepads and input creation
    hardware.uinput.enable = true;
    users.users.${user}.extraGroups = [
      "uinput"
      "video"
    ];

    networking.firewall = lib.mkIf cfg.openFirewall {
      allowedTCPPorts = [
        47984
        47989
        47990
        48010
      ];
      allowedUDPPortRanges = [
        {
          from = 47998;
          to = 48000;
        }
        {
          from = 8000;
          to = 8010;
        }
      ];
    };
  };
}
