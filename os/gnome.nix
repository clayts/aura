{
  pkgs,
  lib,
  style,
  ...
}:
{
  services = {
    desktopManager.gnome.enable = true;
    displayManager.gdm.enable = true;
    # Its own module installs it, so excludePackages can't leave it out
    gnome.gnome-initial-setup.enable = false;
  };
  networking.networkmanager.settings.connectivity.uri =
    "http://nmcheck.gnome.org/check_network_status.txt";
  fonts.packages = map (font: font.package) (builtins.attrValues style.fonts);
  environment = {
    systemPackages = [
      pkgs.nautilus-python # Lets nautilus load ghostty's "Open in Ghostty" extension
      style.icons.package
      style.cursors.package
    ];
    gnome.excludePackages = with pkgs; [
      decibels
      epiphany
      gnome-connections
      gnome-console
      gnome-contacts
      gnome-font-viewer
      gnome-maps
      gnome-music
      gnome-system-monitor
      gnome-tecla
      gnome-text-editor
      gnome-tour
      gnome-weather
      seahorse
      showtime
      simple-scan
      sushi
      xdg-user-dirs-gtk
    ];
  };
  programs.dconf.profiles.gdm.databases = [
    {
      settings = {
        "org/gnome/login-screen".enable-fingerprint-authentication = false;
        # The session gets the cursor size from home-manager's gtk.cursorTheme
        "org/gnome/desktop/interface" = style.gnome.interface // {
          cursor-size = lib.gvariant.mkInt32 style.cursors.size;
        };
      };
    }
  ];
}
