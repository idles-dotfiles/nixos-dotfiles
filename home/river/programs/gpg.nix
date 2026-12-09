{ pkgs, ... }:

{
  services.gpg-agent = {
    enable = true;
    defaultCacheTtl = 1800;
    maxCacheTtl = 1800;
    pinentry.package = pkgs.pinentry-qt;
  };

  services.gpg-agent.extraConfig = ''
    pinentry-program ${pkgs.pinentry-qt}/bin/pinentry
  '';

  # Terminal fallback for SSH/TTY sessions where pinentry-qt can't show
  home.packages = [ pkgs.pinentry-curses ];

  programs.gpg = {
    enable = true;
    settings = {
      auto-key-locate = "local,wkd,keyserver";
      keyserver = "hkps://keys.openpgp.org";
    };
  };
}
