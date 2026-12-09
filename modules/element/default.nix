{
  config,
  lib,
  pkgs,
  ...
}:
{
  options.workstation.element = {
    enable = lib.mkEnableOption "the Element Matrix client";
  };

  config = lib.mkIf config.workstation.element.enable {
    environment.systemPackages = [ pkgs.element-desktop ];
  };
}
