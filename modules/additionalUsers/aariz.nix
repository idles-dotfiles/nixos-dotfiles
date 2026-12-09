{
  config,
  lib,
  pkgs,
  ...
}:
{
  options.workstation.additionalUsers.aariz = {
    enable = lib.mkEnableOption "the aariz user account and its home-manager config";
  };

  config = lib.mkIf config.workstation.additionalUsers.aariz.enable {
    users.users.aariz = {
      isNormalUser = true;
      description = "Aariz Khokhar";
      packages = with pkgs; [ google-chrome ];
      shell = pkgs.bash;
    };

    home-manager.users.aariz = import ../../home/aariz;
  };
}
