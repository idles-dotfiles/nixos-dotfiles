# Timeshift system snapshots.
#
# The root filesystem is ext4, so Timeshift runs in rsync mode: each snapshot
# is a hard-linked copy under /timeshift on the chosen device, so unchanged
# files cost no extra space.
#
# Timeshift's own scheduler writes /etc/cron.d entries, which NixOS ignores
# (no cron daemon here), so a systemd timer runs `timeshift --check` instead;
# that takes a snapshot only when one of the enabled schedules is due.
#
# A starting /etc/timeshift/timeshift.json is copied in only if none exists,
# so settings changed later in the Timeshift GUI are kept across rebuilds.
#
# /nix is excluded: the store is large and NixOS generations already handle
# rolling the system back. /home is excluded too (Timeshift's default); user
# files go to the NAS through workstation.backup.
{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.workstation.timeshift;

  rootDevice = config.fileSystems."/".device or "";
  byUuid = "/dev/disk/by-uuid/";
  rootUuid = if lib.hasPrefix byUuid rootDevice then lib.removePrefix byUuid rootDevice else null;

  bool = b: if b then "true" else "false";

  initialConfig = pkgs.writeText "timeshift.json" (
    builtins.toJSON {
      backup_device_uuid = cfg.deviceUuid;
      parent_device_uuid = "";
      do_first_run = "false";
      btrfs_mode = "false";
      include_btrfs_home_for_backup = "false";
      include_btrfs_home_for_restore = "false";
      stop_cron_emails = "true";
      schedule_monthly = bool (cfg.keep.monthly > 0);
      schedule_weekly = bool (cfg.keep.weekly > 0);
      schedule_daily = bool (cfg.keep.daily > 0);
      schedule_hourly = bool (cfg.keep.hourly > 0);
      schedule_boot = bool (cfg.keep.boot > 0);
      count_monthly = toString cfg.keep.monthly;
      count_weekly = toString cfg.keep.weekly;
      count_daily = toString cfg.keep.daily;
      count_hourly = toString cfg.keep.hourly;
      count_boot = toString cfg.keep.boot;
      date_format = "%Y-%m-%d %H:%M:%S";
      exclude = cfg.exclude;
      exclude-apps = [ ];
    }
  );

  keepOption =
    default: what:
    lib.mkOption {
      type = lib.types.ints.unsigned;
      inherit default;
      description = "How many ${what} snapshots to keep (0 turns that schedule off).";
    };
in
{
  options.workstation.timeshift = {
    enable = lib.mkEnableOption "Timeshift system snapshots";

    deviceUuid = lib.mkOption {
      type = lib.types.str;
      default = if rootUuid != null then rootUuid else "";
      defaultText = lib.literalExpression "UUID of the root filesystem";
      description = "Filesystem UUID of the device that holds the snapshots.";
    };

    keep = {
      boot = keepOption 3 "boot";
      hourly = keepOption 0 "hourly";
      daily = keepOption 5 "daily";
      weekly = keepOption 3 "weekly";
      monthly = keepOption 2 "monthly";
    };

    exclude = lib.mkOption {
      type = lib.types.listOf lib.types.str;
      default = [
        "/nix/*"
        "/var/lib/containers/*"
        "/var/lib/libvirt/images/*"
      ];
      description = "Extra paths Timeshift skips, on top of its built-in excludes.";
    };
  };

  config = lib.mkIf cfg.enable {
    assertions = [
      {
        assertion = cfg.deviceUuid != "";
        message = "workstation.timeshift.deviceUuid must be set (the root filesystem isn't mounted by UUID).";
      }
    ];

    environment.systemPackages = [ pkgs.timeshift ];

    # "C" copies only when the target is missing, so the GUI stays in charge afterwards
    systemd.tmpfiles.rules = [
      "d /etc/timeshift 0755 root root -"
      "C /etc/timeshift/timeshift.json 0644 root root - ${initialConfig}"
    ];

    systemd.services.timeshift-check = {
      description = "Take any Timeshift snapshots that are due";
      # Timeshift shells out to these; the unit's default PATH has none of them
      path = with pkgs; [
        timeshift
        util-linux # lsblk, mount, blkid
        lvm2 # dmsetup
        rsync
        coreutils
        findutils
        gnugrep
        gnused
        gawk
        psmisc
        which
        btrfs-progs
      ];
      serviceConfig = {
        Type = "oneshot";
        ExecStart = "${lib.getExe' pkgs.timeshift "timeshift"} --check --scripted";
        Nice = 19;
        IOSchedulingClass = "idle";
      };
    };

    systemd.timers.timeshift-check = {
      wantedBy = [ "timers.target" ];
      timerConfig = {
        OnBootSec = "10min"; # also covers the "boot" schedule
        OnCalendar = "hourly";
        Persistent = true;
      };
    };
  };
}
