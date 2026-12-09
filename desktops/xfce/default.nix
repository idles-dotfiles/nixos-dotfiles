{ config, lib, ... }:
{
  options.workstation.desktops.xfce = {
    enable = lib.mkEnableOption "the XFCE desktop with LightDM";
  };

  config = lib.mkIf config.workstation.desktops.xfce.enable {
    services.xserver.enable = true;

    services.xserver.desktopManager.xfce.enable = true;
    services.xserver.displayManager.lightdm.enable = true;
  };
}
