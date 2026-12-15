{
  lib,
  packages,
  ...
}:
{
  # The cloud command, and its toggle in Quick Settings (packages/cloud.sh)
  home.packages = [ packages.cloud ];
  programs.gnome-shell.extensions = [ { package = packages.cloud; } ];

  # Runs the mount's rclone, for cloud mount, until Cloud is unmounted
  systemd.user.services.cloud = {
    Unit = {
      Description = "Cloud, the Cloud folder on Google Drive";
      # A rebuild leaves a mounted Cloud as it is
      X-SwitchMethod = "keep-old";
    };
    Service = {
      Type = "notify"; # rclone says when the mount's ready
      ExecStart = "${lib.getExe packages.cloud} serve";
      ExecStopPost = "${lib.getExe packages.cloud} tidy";
    };
  };
}
