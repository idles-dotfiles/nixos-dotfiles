{
  config,
  lib,
  ...
}:
let
  cfg = config.workstation.ai.lmstudio;
in
{
  config = lib.mkIf cfg.enable {
    # LM Studio's Vulkan llama.cpp runtime needs a working Vulkan driver;
    # mesa (RADV) provides it on AMD. hardware.graphics is set in default.nix.
    environment.systemPackages = [ cfg.package ];

    environment.extraInit = lib.mkIf cfg.cli.enable ''
      export PATH="$PATH:$HOME/.lmstudio/bin"
    '';

    networking.firewall.allowedTCPPorts = lib.mkIf cfg.server.openFirewall [ cfg.server.port ];
  };
}
