{
  inputs,
  config,
  lib,
  pkgs,
  shared,
  ...
}:
let
  cfg = config.workstation.core;
  system = pkgs.stdenv.hostPlatform.system;
  allowRootSSH = if cfg.ssh.permitRootLogin then "yes" else "no";
in
{
  config = {
    networking.hostName = cfg.hostname;

    boot = {
      kernelPackages = shared.kernelOptions.${cfg.kernel};
      loader = {
        limine = {
          enable = true;
          # kernels/initrds live on the ESP (4.9G); keep it from filling up
          maxGenerations = 20;
          # Limine doesn't auto-detect other OSes; Windows shares this ESP
          extraEntries = ''
            /Windows
              protocol: efi
              path: boot():/EFI/Microsoft/Boot/bootmgfw.efi
          '';
        };
        efi.canTouchEfiVariables = true;
      };
    };

    time.timeZone = "America/Chicago";

    services.journald.settings.Journal.SystemMaxUse = "200M";

    programs.${cfg.user.shell}.enable = true;

    users.users.${cfg.user.name} = with cfg.user; {
      isNormalUser = true;
      description = fullName;
      extraGroups = [
        "wheel"
        "networkmanager"
        "input"
      ];

      shell = pkgs.${shell};
    };

    security.sudo.extraConfig = ''
      Defaults pwfeedback
    '';

    nixpkgs.config.allowUnfree = cfg.allowUnfree;

    environment.systemPackages = with pkgs; [
      gitFull
      neovim
      btop
      unzip
      mpv
      wl-clipboard
      wireplumber
      brightnessctl
      pulseaudio
      pavucontrol
      ghostty
      git-credential-manager
      gnupg
      yazi
      fastfetch
      cmatrix
      aria2
      wine64Packages.waylandFull
      winetricks
      rom
      tea

      inputs.silicate.packages.${system}.default
      inputs.herdr.packages.${system}.default
      inputs.fast.packages.${system}.default
      inputs.clonee.packages.${system}.default
      inputs.helium.packages.${system}.default
    ];

    nix = {
      gc = {
        automatic = true;
        dates = "weekly";
        options = "--delete-older-than 7d";
      };
      settings = {
        trusted-users = [
          "root"
          cfg.user.name
        ];
        experimental-features = [
          "nix-command"
          "flakes"
        ];
        auto-optimise-store = true;
        # Prebuilt sonora binaries; only hits while sonora keeps its own
        # nixpkgs pin (no `follows` in flake.nix).
        extra-substituters = [ "https://sonora.cachix.org" ];
        extra-trusted-public-keys = [
          "sonora.cachix.org-1:qbPeDsvZPbwUWHpQS5Oe0bjz5oHAVscHem+MCzwrc9Q="
        ];
      };
    };

    programs.nix-ld.enable = true;

    # Also opens UDP 60000-61000 for mosh sessions
    programs.mosh.enable = true;

    i18n = {
      defaultLocale = "en_US.UTF-8";

      extraLocaleSettings = {
        LC_ADDRESS = "en_US.UTF-8";
        LC_IDENTIFICATION = "en_US.UTF-8";
        LC_MEASUREMENT = "en_US.UTF-8";
        LC_MONETARY = "en_US.UTF-8";
        LC_NAME = "en_US.UTF-8";
        LC_NUMERIC = "en_US.UTF-8";
        LC_PAPER = "en_US.UTF-8";
        LC_TELEPHONE = "en_US.UTF-8";
        LC_TIME = "en_US.UTF-8";
      };
    };

    zramSwap = lib.mkIf cfg.zram.enable {
      enable = true;
      algorithm = "zstd";
      memoryPercent = cfg.zram.memoryPercent;
    };

    security.rtkit.enable = true;

    services = {
      xserver.xkb = {
        layout = "us";
        variant = "";
      };

      openssh = {
        enable = true;
        settings.PermitRootLogin = allowRootSSH;
      };
    };
    system.stateVersion = "26.11";
  };
}
