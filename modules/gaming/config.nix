{
  pkgs,
  lib,
  config,
  ...
}:
let
  cfg = config.workstation.gaming;

  # Horizon launcher (not in nixpkgs): official AppImage from
  # github.com/horizon-rust/horizon. Bump version + hash to update.
  horizon-launcher =
    let
      pname = "horizon-launcher";
      version = "0.2.127";
      src = pkgs.fetchurl {
        url = "https://github.com/horizon-rust/horizon/releases/download/launcher%40${version}/horizon-launcher-linux-x86_64.AppImage";
        hash = "sha256-ALnb5AI0qvoxpHIwsGqGFaqCsSAWykgJLT6E5rW/Lwk=";
      };
      contents = pkgs.appimageTools.extract { inherit pname version src; };
    in
    pkgs.appimageTools.wrapType2 {
      inherit pname version src;
      extraInstallCommands = ''
        install -Dm444 ${contents}/horizon-launcher.desktop -t $out/share/applications
        cp -r ${contents}/usr/share/icons $out/share/
      '';
    };
in
{
  config = lib.mkMerge [
    (lib.mkIf cfg.enable {
      environment.systemPackages = with pkgs; [
        steam
        xterm
        prismlauncher
        nvtop
      ] ++ [ horizon-launcher ];

      programs.steam = {
        enable = true;
        remotePlay.openFirewall = true;
      };

      programs.gamemode.enable = true;

      programs.epic-games-launcher.enable = true;

      # GPU Driver
      hardware.graphics = {
        enable = true;
        enable32Bit = true;
        extraPackages = with pkgs; [
          mesa
          vulkan-loader
          vulkan-validation-layers
        ];
      };

      services.xserver.videoDrivers = [ "amdgpu" ];
    })

    (lib.mkIf cfg.macro.enable {
      environment.systemPackages = [ pkgs.xclicker ];

      boot.kernelModules = [ "uinput" ];

      services.udev.extraRules = ''
        KERNEL=="uinput", GROUP="input", MODE="0660"
      '';

      users.users.${config.workstation.core.user.name}.extraGroups = [ "input" ];
    })
  ];
}
