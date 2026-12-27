{
  config,
  lib,
  pkgs,
  inputs,
  ...
}:
let
  cfg = config.workstation.ai.claudeCode;
  user = config.workstation.core.user.name;
in
{
  config = lib.mkIf cfg.enable {
    environment.systemPackages = [
      cfg.package
    ]
    ++
      lib.optional cfg.desktop.enable
        inputs.claude-desktop.packages.${pkgs.stdenv.hostPlatform.system}.default;

    environment.sessionVariables =
      lib.optionalAttrs (cfg.model != null) { ANTHROPIC_MODEL = cfg.model; }
      // lib.optionalAttrs cfg.disableAutoUpdater { DISABLE_AUTOUPDATER = "1"; }
      // lib.optionalAttrs cfg.disableTelemetry { DISABLE_TELEMETRY = "1"; }
      // lib.optionalAttrs cfg.disableNonEssentialTraffic {
        CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC = "1";
      }
      // cfg.environment;

    environment.etc."claude-code/managed-settings.json" = lib.mkIf (cfg.managedSettings != { }) {
      text = builtins.toJSON cfg.managedSettings;
    };

    # Cowork in the desktop app runs a VM over vsock
    boot.kernelModules = lib.mkIf (cfg.desktop.enable && cfg.cowork.enable) [ "vhost_vsock" ];
    users.users.${user}.extraGroups = lib.mkIf (cfg.desktop.enable && cfg.cowork.enable) [ "kvm" ];
  };
}
