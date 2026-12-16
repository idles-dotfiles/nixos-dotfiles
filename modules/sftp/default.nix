{
  config,
  lib,
  pkgs,
  ...
}:
{
  options.workstation.sftp = {
    enable = lib.mkEnableOption "SFTP/FTP clients (FileZilla, sshfs, rclone) and sftp:// link handling";
  };

  config = lib.mkIf config.workstation.sftp.enable {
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
  };
}
