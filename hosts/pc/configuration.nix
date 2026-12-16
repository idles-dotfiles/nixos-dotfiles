{
  pkgs,
  inputs,
  ...
}:

{
  imports = [
    ./hardware-configuration.nix
    inputs.home-manager.nixosModules.default

    # All modules are opt-in via `workstation.*` options below
    ../../modules
    ../../desktops
    # Imported here rather than in modules/default.nix; enabled via workstation.lmstudio below
    ../../modules/lmstudio/lmstudio.nix
  ];

  services.keyd = {
    enable = false;

    keyboards.default = {
      ids = [ "*" ];

      settings = {
        main = {
          capslock = "esc";
        };
      };
    };
  };

  services.vice.enable = true;

  workstation = {
    core = {
      kernel = "latest";
      allowUnfree = true;
      ssh.permitRootLogin = true;
      zram.enable = true;

      user = {
        name = "river";
        fullName = "Maaz Khokhar";
        shell = "fish";
      };
    };

    networking = {
      core = {
        firewall = {
          allowPing = true;
          ports.tcp = [
            22
            80
            5900
            16570
            18789
          ];
        };
      };
      tailscale.enable = true;
    };

    virtualization = {
      user = "river";

      qemu = {
        enable = true;
        containers = true;
        spiceUSBRedirection = true;
        virtManager = true;
        bootModules = [
          "kvm-amd"
        ];
      };

      docker = {
        enable = true;
        packages.enable = true;
      };

      lima.enable = false;
    };

    development = {
      enable = true;
      rust.enable = true;
      typescript.enable = true;
      go.enable = false;
      python.enable = true;
      engines = {
        unity.enable = false;
        robloxstudio.enable = true;
      };
      claude.enable = true;
    };

    gaming = {
      enable = true;
      macro.enable = true;
    };

    desktops = {
      plasma.enable = true;
      hyprland.enable = true;
      xfce.enable = false;
    };

    bluetooth.enable = true;
    obs.enable = true;
    sunshine.enable = true;

    ollama = {
      enable = false;
      acceleration = "rocm";
    };

    # Web UI at http://localhost:8188; models live in /var/lib/comfyui/models
    comfyui = {
      enable = true;
      acceleration = "rocm";
    };

    epomaker.enable = true;
    additionalUsers.aariz.enable = true;

    bitwarden.enable = true;
    music.enable = true;

    element.enable = true;
    termius.enable = true;
    lmstudio = {
      enable = true;
      package = pkgs.lmstudio;
    };

    immich-ml = {
      enable = true;
      # Keep in step with the Immich server's version
      version = "v3.4.2";
      allowedSources = [ "10.0.1.18" ];
    };

    # Local Timeshift snapshots of / (rsync mode on ext4), kept in /timeshift
    timeshift.enable = true;

    # Nightly restic backups of /home to rest-server on the NAS (10.0.1.12).
    # Before enabling, create /etc/nixos-secrets/restic-password and
    # /etc/nixos-secrets/restic-rest-auth (see modules/backup/default.nix).
    backup = {
      enable = false;
      restUser = "pc";
    };
  };

  programs = {
    lookapp.enable = true;
    nix-ld.libraries = with pkgs; [
      brotli
      stdenv.cc.cc.lib
    ];
  };

  systemd.network.wait-online.enable = false;
  boot.initrd.systemd.network.wait-online.enable = false;
  services.flatpak.enable = true;

  networking.firewall.allowedTCPPorts = [
    5900
    16570
    18789
  ];

  hardware = {
    enableAllFirmware = true;
    enableRedistributableFirmware = true;
  };

  environment.systemPackages = with pkgs; [
    filezilla # GUI client for SFTP, FTP and FTPS
    sshfs # mounts a remote directory as a local folder
    rclone # handles SFTP, S3, WebDAV and more; can mount too
    # filezilla's own .desktop entry doesn't claim sftp:// links, so browser
    # "Launch SFTP" buttons (e.g. the game panel) have nothing to open them
    (makeDesktopItem {
      name = "filezilla-sftp-handler";
      desktopName = "FileZilla (sftp:// links)";
      exec = "filezilla %u";
      icon = "filezilla";
      noDisplay = true;
      mimeTypes = [
        "x-scheme-handler/sftp"
        "x-scheme-handler/ftp"
      ];
    })
  ];

  xdg.mime.defaultApplications = {
    "x-scheme-handler/sftp" = "filezilla-sftp-handler.desktop";
    "x-scheme-handler/ftp" = "filezilla-sftp-handler.desktop";
  };

}
