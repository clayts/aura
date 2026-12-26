{
  inputs,
  config,
  lib,
  pkgs,
  ...
}:
let
  systemIcons = pkgs.runCommand "firefox-system-icons.css" { } ''
    sed -E 's|url\("(moz-icon://stock/[^?"]+)\?size=dialog"\)|image-set(url("\1?size=16") 1x, url("\1?size=16\&scale=2") 2x, url("\1?size=16\&scale=3") 3x)|' \
      ${inputs.firefox-theme}/theme/system-icons.css >$out
  '';
in
{
  # Only web pages and links
  xdg.mimeApps.defaultApplications = lib.genAttrs [
    "text/html"
    "application/xhtml+xml"
    "x-scheme-handler/http"
    "x-scheme-handler/https"
  ] (_: "firefox.desktop");
  programs.firefox = {
    enable = true;
    policies = {
      DisableTelemetry = true;
      DisableFirefoxStudies = true;
      ExtensionSettings = {
        "uBlock0@raymondhill.net" = {
          install_url = "https://addons.mozilla.org/firefox/downloads/latest/ublock-origin/latest.xpi";
          installation_mode = "force_installed";
          private_browsing = true;
        };
      };
      # uBlock's managed storage, given through policy rather than a managed-storage file
      "3rdparty".Extensions."uBlock0@raymondhill.net".userSettings = [
        [
          "prefetchingDisabled"
          "false"
        ]
      ];
    };
    profiles = {
      default = {
        userChrome = ''
          @import "${inputs.firefox-theme}/userChrome.css";
          @import "${systemIcons}" screen and -moz-pref("gnomeTheme.systemIcons");
          #nav-bar-overflow-button {
            display: none !important;
          }
          /* 7px between the tabs and the window's sides, rather than the theme's 6px */
          #TabsToolbar {
            padding-inline: 4px !important;
          }
          /* The search icon in an empty URL bar, in the square a page's shield
             takes, 9px in, rather than 4px from the bar's rounded end */
          #identity-box[pageproxystate="invalid"] {
            padding-inline: 5px !important;
          }
          @media -moz-pref("gnomeTheme.systemIcons") {
            /* Colour system icons like the theme's own ones, rather than a fixed grey */
            :root {
              --gnome-window-icons-hack-filter: brightness(0) opacity(0.8) !important;
              @media (prefers-color-scheme: dark) {
                --gnome-window-icons-hack-filter: brightness(0) invert(1) !important;
              }
            }
            /* The theme shrinks these to exactly the icon's size, so their rounded corners clip it */
            toolbar .toolbarbutton-1 > .toolbarbutton-icon,
            #downloads-indicator-icon {
              border-radius: 0 !important;
            }
          }
        '';
        userContent = ''@import "${inputs.firefox-theme}/userContent.css";'';
        extraConfig = builtins.readFile "${inputs.firefox-theme}/configuration/user.js";
        settings = {
          "spellchecker.dictionary_path" = "${pkgs.hunspellDicts.en_GB-ize}/share/hunspell";
          "spellchecker.dictionary" = "en-GB,en_GB";
          "intl.accept_languages" = "en-GB,en";
          "browser.tabs.insertAfterCurrent" = true;
          "middlemouse.paste" = config.dconf.settings."org/gnome/desktop/interface".gtk-enable-primary-paste;
          #[HACK] Lets the camera work. Remove once it's on by default in about:config
          "media.webrtc.camera.allow-pipewire" = true;
          "browser.urlbar.scotchBonnet.enableOverride" = false; # disable search engine dropdown in address bar
          "sidebar.verticalTabs" = false;
          "sidebar.main.tools" = "";
          "sidebar.revamp" = false;
          "browser.tabs.groups.enabled" = false;
          "browser.newtabpage.pinned" = "";
          "browser.topsites.contile.enabled" = false;
          "browser.newtabpage.activity-stream.showSponsored" = false;
          "browser.newtabpage.activity-stream.system.showSponsored" = false;
          "browser.newtabpage.activity-stream.showSponsoredTopSites" = false;
          "browser.toolbars.bookmarks.visibility" = "never";
          "browser.aboutConfig.showWarning" = false;
          "browser.cache.disk.smart_size.enabled" = false; # Otherwise capacity is ignored
          "browser.cache.disk.capacity" = 256 * 1024;
          "browser.cache.disk.parent_directory" = "/run/user/${toString config.home.uid}/firefox";
          "gnomeTheme.hideSingleTab" = true;
          "gnomeTheme.systemIcons" = true;
          "gnomeTheme.closeOnlySelectedTabs" = true;
          "browser.uiCustomization.state" = {
            "placements" = {
              "widget-overflow-fixed-list" = [ ];
              "unified-extensions-area" = [ "ublock0_raymondhill_net-browser-action" ];
              "nav-bar" = [
                "back-button"
                "forward-button"
                "stop-reload-button"
                "customizableui-special-spring1"
                "vertical-spacer"
                "firefox-view-button"
                "urlbar-container"
                "new-tab-button"
                "customizableui-special-spring2"
                "downloads-button"
                "unified-extensions-button"
                "reset-pbm-toolbar-button"
              ];
              "toolbar-menubar" = [ "menubar-items" ];
              "TabsToolbar" = [
                "tabbrowser-tabs"
                "alltabs-button"
              ];
              "vertical-tabs" = [ ];
              "PersonalToolbar" = [
                "import-button"
                "personal-bookmarks"
              ];
            };
            #[HACK] Above Firefox's own layout version (kVersion in
            # CustomizableUI.sys.mjs, 28 for now). Firefox migrates a layout
            # saved with an older one, and as home-manager rewrites it at every
            # start, would do so each time; it only checks for older ones, so
            # any higher number does, without reading Firefox's own from the
            # installed Firefox. Remove if home-manager stops rewriting it
            "currentVersion" = 1000;
          };
          "browser.newtabpage.activity-stream.feeds.section.highlights" = false;
          "browser.newtabpage.activity-stream.feeds.section.topstories" = false;
          "browser.newtabpage.activity-stream.showSearch" = false;
          "browser.newtabpage.activity-stream.topSitesRows" = 3;
        };
      };
    };
  };
}
