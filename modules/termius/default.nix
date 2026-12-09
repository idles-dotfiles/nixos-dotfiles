{
  config,
  lib,
  pkgs,
  ...
}:
{
  options.workstation.termius = {
    enable = lib.mkEnableOption "the Termius SSH client";
  };

  config = lib.mkIf config.workstation.termius.enable {
    environment.systemPackages = [ pkgs.termius ];
  };
}
