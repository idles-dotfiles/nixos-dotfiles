# Nightly restic backups of this machine to the NAS.
#
# protocol = "rest" (default): talks to restic's rest-server running on the NAS,
#   e.g. the restic/rest-server container started with
#     --private-repos [--append-only]
#   Repo URL: rest:http://<host>:<port>/<restUser>/
#   (with --private-repos a login can only reach paths under its own name).
#
# protocol = "smb" / "nfs": mounts a share on demand (systemd automount) at
#   `mountPoint` and keeps the repo in `repoSubdir` inside it.
#
# Secrets stay out of the Nix store; create these by hand, root-owned, mode 0600:
#   /etc/nixos-secrets/restic-password   the repo password, one line. Lose it
#                                        and the backups are unreadable.
#   /etc/nixos-secrets/restic-rest-auth  (rest) RESTIC_REST_USERNAME=...
#                                               RESTIC_REST_PASSWORD=...
#   /etc/nixos-secrets/nas-smb           (smb) username=... / password=...
#
# The first run creates the repo (initialize = true).
{ config, lib, ... }:
let
  cfg = config.workstation.backup;
  isMount = cfg.protocol != "rest";
in
{
  options.workstation.backup = {
    enable = lib.mkEnableOption "nightly restic backups to the NAS";

    host = lib.mkOption {
      type = lib.types.str;
      default = "10.0.1.12";
      description = "Address of the NAS.";
    };

    protocol = lib.mkOption {
      type = lib.types.enum [
        "rest"
        "smb"
        "nfs"
      ];
      default = "rest";
      description = "restic rest-server on the NAS, or a mounted SMB/NFS share.";
    };

    # --- rest ---
    restPort = lib.mkOption {
      type = lib.types.port;
      default = 8000;
      description = "Port rest-server listens on.";
    };

    restUser = lib.mkOption {
      type = lib.types.str;
      default = config.networking.hostName;
      defaultText = lib.literalExpression "config.networking.hostName";
      description = "rest-server login; the repo lives at /<restUser>/ on the server.";
    };

    restAuthFile = lib.mkOption {
      type = lib.types.str;
      default = "/etc/nixos-secrets/restic-rest-auth";
      description = "Environment file with RESTIC_REST_USERNAME and RESTIC_REST_PASSWORD.";
    };

    # --- smb / nfs ---
    share = lib.mkOption {
      type = lib.types.str;
      default = "";
      example = "backups";
      description = ''
        SMB share name (//host/<share>) or NFS export path (host:<share>).
        Required for protocol "smb" and "nfs".
      '';
    };

    smbCredentialsFile = lib.mkOption {
      type = lib.types.str;
      default = "/etc/nixos-secrets/nas-smb";
      description = "cifs credentials file (username=/password= lines).";
    };

    mountPoint = lib.mkOption {
      type = lib.types.str;
      default = "/mnt/nas-backup";
      description = "Where the SMB/NFS share is mounted.";
    };

    # --- common ---
    repoSubdir = lib.mkOption {
      type = lib.types.str;
      default = config.networking.hostName;
      defaultText = lib.literalExpression "config.networking.hostName";
      description = "Directory inside the SMB/NFS share holding this machine's repo.";
    };

    passwordFile = lib.mkOption {
      type = lib.types.str;
      default = "/etc/nixos-secrets/restic-password";
      description = "File with the restic repository password.";
    };

    paths = lib.mkOption {
      type = lib.types.listOf lib.types.str;
      default = [ "/home" ];
      description = "What to back up.";
    };

    exclude = lib.mkOption {
      type = lib.types.listOf lib.types.str;
      default = [
        "/home/*/.cache"
        "/home/*/.local/share/Trash"
        "/home/*/.local/share/Steam"
        "/home/*/.local/share/containers"
        "/home/*/.npm"
        "/home/*/.cargo/registry"
        "/home/*/go/pkg"
        "**/node_modules"
        "**/target"
        "**/.venv"
      ];
      description = "Patterns restic skips.";
    };

    schedule = lib.mkOption {
      type = lib.types.str;
      default = "daily";
      example = "*-*-* 03:00:00";
      description = "systemd OnCalendar expression.";
    };

    prune = lib.mkOption {
      type = lib.types.listOf lib.types.str;
      default = [
        "--keep-daily 7"
        "--keep-weekly 5"
        "--keep-monthly 12"
      ];
      description = ''
        restic forget options applied after each backup. Set to [ ] if
        rest-server runs with --append-only: the client can't delete then,
        so prune from the NAS side instead.
      '';
    };
  };

  config = lib.mkIf cfg.enable {
    assertions = [
      {
        assertion = isMount -> cfg.share != "";
        message = "workstation.backup.share must be set when protocol is \"${cfg.protocol}\".";
      }
    ];

    services.restic.backups.nas = {
      repository =
        if isMount then
          "${cfg.mountPoint}/${cfg.repoSubdir}"
        else
          "rest:http://${cfg.host}:${toString cfg.restPort}/${cfg.restUser}/";
      environmentFile = lib.mkIf (!isMount) cfg.restAuthFile;
      inherit (cfg) passwordFile paths exclude;
      initialize = true;
      pruneOpts = cfg.prune;
      extraBackupArgs = [ "--exclude-caches" ];
      timerConfig = {
        OnCalendar = cfg.schedule;
        Persistent = true; # catch up if the PC was off at the scheduled time
        RandomizedDelaySec = "30m";
      };
    };

    # Triggers the automount before restic starts (the upstream module already
    # orders the service after network-online.target)
    systemd.services.restic-backups-nas.unitConfig.RequiresMountsFor = lib.mkIf isMount [
      cfg.mountPoint
    ];

    boot.supportedFilesystems = lib.mkIf isMount [
      (if cfg.protocol == "smb" then "cifs" else "nfs")
    ];

    fileSystems = lib.mkIf isMount {
      ${cfg.mountPoint} = {
        device = if cfg.protocol == "smb" then "//${cfg.host}/${cfg.share}" else "${cfg.host}:${cfg.share}";
        fsType = if cfg.protocol == "smb" then "cifs" else "nfs";
        options = [
          # Mount on first access, not at boot, so a NAS that's down can't hang startup
          "noauto"
          "x-systemd.automount"
          "x-systemd.idle-timeout=600"
          "x-systemd.mount-timeout=30"
          "_netdev"
        ]
        ++ lib.optionals (cfg.protocol == "smb") [
          "credentials=${cfg.smbCredentialsFile}"
          "uid=0"
          "gid=0"
          "file_mode=0600"
          "dir_mode=0700"
          "vers=3.0"
        ];
      };
    };
  };
}
