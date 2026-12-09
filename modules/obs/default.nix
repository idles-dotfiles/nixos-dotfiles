{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.workstation.obs;
in
{
  options.workstation.obs = {
    enable = lib.mkEnableOption "OBS Studio";

    virtualCamera = lib.mkEnableOption "the OBS virtual camera (v4l2loopback)";

    plugins = lib.mkOption {
      type = with lib.types; listOf package;
      default = with pkgs.obs-studio-plugins; [
        wlrobs
        obs-backgroundremoval
        obs-pipewire-audio-capture
        obs-vaapi
        obs-gstreamer
        obs-vkcapture
      ];
      defaultText = lib.literalExpression "[ wlrobs obs-backgroundremoval obs-pipewire-audio-capture obs-vaapi obs-gstreamer obs-vkcapture ]";
      description = "OBS plugins to install.";
    };

    graphicsTools.enable = lib.mkEnableOption "image editing tools (GIMP, Pinta, Google Fonts)" // {
      default = true;
    };
  };

  config = lib.mkIf cfg.enable {
    programs.obs-studio = {
      enable = true;
      enableVirtualCamera = cfg.virtualCamera;
      plugins = cfg.plugins;
    };

    environment.systemPackages = [
      pkgs.kdePackages.kdenlive
    ]
    ++ lib.optionals cfg.graphicsTools.enable (
      with pkgs;
      [
        gimp
        google-fonts
        pinta
      ]
    );
  };
}
