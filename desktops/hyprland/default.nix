{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.workstation.desktops.hyprland;
in
{
  options.workstation.desktops.hyprland = {
    enable = lib.mkEnableOption "the Hyprland compositor";

    extraPackages.enable = lib.mkEnableOption "the Hyprland desktop tooling (bar, launcher, lock, etc.)" // {
      default = true;
    };
  };

  config = lib.mkIf cfg.enable {
    programs.hyprland.enable = true;

    xdg.portal = {
      enable = true;
      extraPortals = [ pkgs.xdg-desktop-portal-hyprland ];
    };

    services.displayManager.sddm.enable = true;
    services.displayManager.sddm.wayland.enable = true;

    environment.systemPackages = lib.optionals cfg.extraPackages.enable (
      with pkgs;
      [
        hyprpolkitagent
        hyprlock
        hyprshot
        rofi
        networkmanagerapplet
        kdePackages.dolphin
        wayvnc
        awww
        mpvpaper
        waybar
        quickshell
        qt6.qtdeclarative
        wlogout
      ]
    );
  };
}
