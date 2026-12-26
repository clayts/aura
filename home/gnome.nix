{
  pkgs,
  lib,
  config,
  style,
  packages,
  inputs,
  ...
}:
let
  wallpaper = "${config.xdg.dataHome}/earthpaper/image.jpeg";
  blankWallpaper = pkgs.runCommand "blank-wallpaper.jpeg" { } ''
    ${lib.getExe' pkgs.imagemagick "magick"} -size 1920x1200 'gradient:${style.colors.grey1}-${style.colors.grey0}' $out
  '';
in
{
  home.packages = with pkgs; [
    packages.sabaki
    dolphin-emu
    (inputs.totk.packages.${pkgs.stdenv.hostPlatform.system}.default.override {
      #[HACK] It flickers white at sunset on this laptop's graphics. Remove once
      # it doesn't with this set to true, which a Mesa or TotK Recomp update may fix
      lensFlare = false;
    })
    packages.earthpaper
    packages.safe
    gnome-firmware
    file-roller
    eyedropper
    celluloid
    gitte
    impression
    #[HACK] The build looks for its copy of nvtop where cargo 1.100 puts it, which
    # isn't where the package does. Remove once
    # https://github.com/NixOS/nixpkgs/pull/607267 reaches nixos-unstable
    (mission-center.overrideAttrs (old: {
      postPatch = old.postPatch + ''
        mkdir -p build/subprojects/magpie/src/debug/build/magpie-platform-linux
        ln -sfn ../native build/subprojects/magpie/src/debug/build/magpie-platform-linux/native
      '';
    }))
    #[HACK] The build checks for Python metadata named proton-vpn, but it's named
    # proton-vpn-gtk-app. Remove once https://github.com/NixOS/nixpkgs/pull/607213
    # reaches nixos-unstable
    (proton-vpn.overrideAttrs { dontCheckPythonMetadata = true; })
  ];

  # Extensions
  programs.gnome-shell = {
    enable = true;
    extensions = map (package: { inherit package; }) (
      with pkgs.gnomeExtensions;
      [
        appindicator
        alphabetical-app-grid
        just-perfection
        auto-power-profile
        preserve-battery-health
        packages.proton-vpn-toggle
        packages.cloud # and with it the cloud command
      ]
    );
  };

  # ProtonVPN
  xdg.configFile = {
    "Proton/VPN/settings.json".text = builtins.toJSON {
      protocol = "wireguard";
      killswitch = 1;
      custom_dns = {
        enabled = false;
        ip_list = [ ];
      };
      ipv6 = true;
      anonymous_crash_reports = true;
      features = {
        netshield = 2; # 0 off, 1 malware, 2 malware, ads and trackers
        moderate_nat = false;
        vpn_accelerator = true;
        port_forwarding = false;
        split_tunneling = {
          enabled = false;
          mode = "exclude";
          config_by_mode = lib.genAttrs [ "exclude" "include" ] (mode: {
            inherit mode;
            app_paths = [ ];
            ip_ranges = [ ];
          });
        };
      };
    };
    "Proton/VPN/app-config.json".text = builtins.toJSON {
      tray_pinned_servers = [ ];
      connect_at_app_startup = "CH";
      start_app_minimized = true;
    };
  };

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

  # Earthpaper
  home.activation.earthpaper = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    if [[ ! -e ${lib.escapeShellArg wallpaper} ]]; then
      run install -D -m 644 ${blankWallpaper} ${lib.escapeShellArg wallpaper}
    fi
  '';
  systemd.user = {
    services = {
      earthpaper-init = {
        Unit.Description = "Fetch an Earth View wallpaper to replace the blank one";
        Service = {
          Type = "oneshot";
          ExecCondition = "${lib.getExe' pkgs.diffutils "cmp"} -s ${wallpaper} ${blankWallpaper}";
          ExecStart = "${lib.getExe' pkgs.systemd "systemctl"} --user start --no-block earthpaper.service";
        };
        Install.WantedBy = [ "default.target" ];
      };
      earthpaper = {
        Unit.Description = "Fetch a new Earth View wallpaper";
        Service = {
          Type = "oneshot";
          ExecStart = lib.getExe (
            pkgs.writeShellApplication {
              name = "earthpaper-online";
              runtimeInputs = [ pkgs.networkmanager ];
              text = ''
                # Listen before the first look, so a change in between isn't missed
                exec {monitor}< <(LC_ALL=C nmcli --colors no monitor)
                until [[ $(nmcli -t networking connectivity) == full ]]; do
                    echo "Waiting for an internet connection..."
                    # Look again at each change NetworkManager reports
                    IFS= read -r _ <&"$monitor" || exit 1
                done
                kill $!
                exec ${lib.getExe packages.earthpaper} ${lib.escapeShellArg wallpaper}
              '';
            }
          );
        };
      };
    };
    timers.earthpaper = {
      Unit.Description = "Fetch a new Earth View wallpaper every day";
      Timer = {
        OnCalendar = "daily";
        Persistent = true;
      };
      Install.WantedBy = [ "timers.target" ];
    };
  };

  # Folder icons
  xdg.configFile."autostart/folder-icons.desktop".text =
    let
      icons = {
        ${config.xdg.userDirs.download} = "folder-download";
        ${config.xdg.userDirs.projects} = "folder-code";
        "${config.home.homeDirectory}/Safe" = "folder-private";
      };
      script = pkgs.writeShellScript "folder-icons" (
        lib.concatLines (
          lib.mapAttrsToList (
            dir: icon:
            "${lib.getExe' pkgs.glib "gio"} set ${lib.escapeShellArg dir} metadata::custom-icon-name ${icon}"
          ) icons
        )
      );
    in
    ''
      [Desktop Entry]
      Type=Application
      Name=Folder icons
      Exec=${script}
      X-GNOME-Autostart-enabled=true
      NoDisplay=true
    '';

  gtk = {
    enable = true;
    iconTheme = style.icons;
    gtk3.theme = {
      name = "adw-gtk3";
      package = pkgs.adw-gtk3;
    };
    cursorTheme = style.cursors;
  };
  xdg.desktopEntries = {
    "org.gnome.Extensions" = {
      name = "Extensions";
      noDisplay = true;
    };
    "cups" = {
      name = "Cups";
      noDisplay = true;
    };
    "btop" = {
      name = "btop++";
      noDisplay = true;
    };
  };
  dconf.settings = {
    "org/gnome/shell".favorite-apps = [
      "firefox.desktop"
      "org.gnome.Nautilus.desktop"
    ];
    "org/gnome/settings-daemon/plugins/power" = {
      ambient-enabled = false;
    };
    "org/gnome/shell/extensions/auto-power-profile".bat = "power-saver";
    "org/gnome/shell/extensions/just-perfection" = {
      panel = false;
      panel-in-overview = true;
      activities-button = false;
      quick-settings-dark-mode = false;
      quick-settings-night-light = false;
      quick-settings-airplane-mode = false;
      window-preview-caption = false;
      background-menu = false;
      support-notifier-type = 0;
      workspace-switcher-should-show = true;
      window-demands-attention-focus = true;
    };
    "org/gnome/shell/extensions/appindicator".tray-pos = "left";
    "org/gnome/shell/window-switcher".current-workspace-only = false;
    "org/gnome/mutter" = {
      dynamic-workspaces = true;
      edge-tiling = true;
      workspaces-only-on-primary = true;
    };
    "org/gnome/desktop/interface" = style.gnome.interface // {
      gtk-enable-primary-paste = false;
      enable-hot-corners = false;
    };
    "org/gnome/desktop/background" = {
      picture-uri = wallpaper;
      picture-uri-dark = wallpaper;
    };
    "org/gnome/desktop/peripherals/touchpad" = {
      disable-while-typing = false; # Required for touchpad/keyboard games
      speed = 0.1;
      tap-to-click = false;
    };
    "org/gnome/desktop/privacy" = {
      remove-old-trash-files = true;
      old-files-age = lib.gvariant.mkUint32 1;
    };
    "org/gnome/desktop/wm/keybindings" = {
      toggle-fullscreen = [ "<Super>f" ];
      close = [ "<Super>q" ];
      switch-windows = [ "<Super>Tab" ];
      switch-windows-backward = [ "<Shift><Super>Tab" ];
      move-to-center = [ "<Super>c" ];
    };
    "org/gnome/desktop/app-folders".folder-children = [ "Game" ];
    "org/gnome/desktop/app-folders/folders/Game" = {
      name = "Game";
      categories = [ "Game" ];
    };
    "org/gtk/gtk4/settings/file-chooser".sort-directories-first = true;
    "org/gtk/settings/file-chooser".sort-directories-first = true;
    "org/gnome/nautilus/icon-view".default-zoom-level = "medium";
    "org/gnome/nautilus/list-view".use-tree-view = true;
    "org/gnome/nautilus/preferences".show-delete-permanently = true;
    "org/gnome/settings-daemon/plugins/housekeeping".donation-reminder-enabled = false;
    "org/gnome/settings-daemon/plugins/media-keys" = {
      play = [ "XF86Favorites" ];
      custom-keybindings = [
        "/org/gnome/settings-daemon/plugins/media-keys/custom-keybindings/terminal/"
      ];
    };
    "org/gnome/settings-daemon/plugins/media-keys/custom-keybindings/terminal" = {
      name = "Terminal";
      binding = "<Super>Return";
      command = "ghostty +new-window";
    };
    #[HACK] Silences annoying daily beeps. Remove once they don't come back without it
    "org/gnome/evolution-data-server/calendar".notify-enable-audio = false;
    "io/missioncenter/MissionCenter" = {
      first-time-running = false;
      performance-show-fans = false;
      apps-page-merged-process-stats = true;
      performance-smooth-graphs = true;
      performance-sliding-graphs = true;
      apps-page-core-count-affects-percentages = true;
    };
    "de/wwwtech/gitte".compact-mode = true;
  };
}
