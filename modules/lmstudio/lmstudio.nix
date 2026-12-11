{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.workstation.lmstudio;
in
{
  options.workstation.lmstudio = {
    enable = lib.mkEnableOption "LM Studio, a desktop GUI for running local LLMs";

    package = lib.mkPackageOption pkgs "lmstudio" { };
  };

  config = lib.mkIf cfg.enable {
    environment.systemPackages = [
      cfg.package
      # Watch VRAM usage to confirm models are fully offloaded to the GPU
      pkgs.nvtop
    ];

    # LM Studio's Vulkan llama.cpp runtime needs a working Vulkan driver;
    # mesa (RADV) provides it on AMD.
    hardware.graphics.enable = lib.mkDefault true;
  };
}
