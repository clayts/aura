{ pkgs }:
(import ./lib.nix).generate rec {
  inherit pkgs;
  fonts = {
    sans = {
      name = "DeepMind Sans";
      weight = "Medium";
      size = 11;
      package = pkgs.dm-sans;
    };
    serif = {
      name = "Libre Baskerville";
      size = 11;
      package = pkgs.libre-baskerville;
    };
    mono = {
      name = "Maple Mono NF";
      size = 10;
      package = pkgs.maple-mono.NF;
      features = [
        "calt"
        "cv02"
        "cv01"
        "cv65"
        "cv66"
        "ss03"
        "ss06"
        "ss11"
      ];
    };
    emoji = {
      name = "Noto Color Emoji";
      size = 10;
      package = pkgs.noto-fonts-color-emoji;
    };
  };
  colors = pkgs.lib.importJSON ./colors.json;
  icons = {
    name = "MoreWaita";
    package = pkgs.morewaita-icon-theme;
  };
  cursors = {
    name = "phinger-cursors-dark";
    package = pkgs.phinger-cursors;
    size = 32;
  };
  gnome = {
    scheme = "default";
    accent = colors.blue;
  };
}
