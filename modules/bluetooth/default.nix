{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.workstation.bluetooth;
in
{
  options.workstation.bluetooth = {
    enable = lib.mkEnableOption "Bluetooth support";

    powerOnBoot = lib.mkEnableOption "powering on the Bluetooth controller at boot" // {
      default = true;
    };

    experimental = lib.mkEnableOption "experimental BlueZ features (e.g. battery reporting)" // {
      default = true;
    };

    blueman.enable = lib.mkEnableOption "the Blueman Bluetooth manager" // {
      default = true;
    };
  };

  config = lib.mkIf cfg.enable {
    hardware.bluetooth = {
      enable = true;
      powerOnBoot = cfg.powerOnBoot;
      settings = {
        General.Experimental = cfg.experimental;
        Policy.AutoEnable = cfg.powerOnBoot;
      };
    };

    environment.systemPackages =
      with pkgs;
      [
        bluez
        bluez-tools
      ]
      ++ lib.optionals cfg.blueman.enable [ blueman ];

    services.blueman.enable = cfg.blueman.enable;
  };
}
