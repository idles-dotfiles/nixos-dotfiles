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
  ];

  environment.systemPackages = with pkgs; [
    stow
    termius
    kdePackages.partitionmanager
    python3
    fastfetch
    localsend
    nvtopPackages.amd
    pinentry-curses
    github-copilot-cli
    xclicker
    slack
    mosh
    code-cursor
    kdePackages.kdenlive
    kdePackages.kwallet
    kdePackages.kwallet-pam
    element-desktop
    cmatrix
    rustdesk-flutter
    wine64Packages.waylandFull
    winetricks
    aria2
    github-cli
  ];

  programs.kdeconnect.enable = true;

  services.keyd = {
    enable = true;

    keyboards.default = {
      ids = [ "*" ];

      settings = {
        main = {
          capslock = "esc";
          #right = "up";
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

    epomaker.enable = true;
    additionalUsers.aariz.enable = true;

    bitwarden.enable = true;
    music.enable = true;
  };
  programs.nix-ld.libraries = with pkgs; [
    brotli
    stdenv.cc.cc.lib
  ];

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
}
