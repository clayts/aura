{ pkgs }:
let
  katago-config = pkgs.writeText "config" ''
    logAllGTPCommunication = false
    logSearchInfo = false
    logToStderr = false
    rules = tromp-taylor
    allowResignation = true
    resignThreshold = -0.90
    resignConsecTurns = 3
    # Root visits per move, counting ones kept from pondering. About 3s at
    # ~35 visits/s on the Arc iGPU with this b28 net
    maxVisits = 100
    # Think on the player's time, so moves often start from a reused tree
    ponderingEnabled = true
    maxVisitsPondering = 1000
    maxTimePondering = 60.0
    lagBuffer = 1.0
    numSearchThreads = 5
    searchFactorAfterOnePass = 0.50
    searchFactorAfterTwoPass = 0.25
    searchFactorWhenWinning = 0.40
    searchFactorWhenWinningThreshold = 0.95
  '';
  neural-network = pkgs.fetchurl {
    url = "https://media.katagotraining.org/uploaded/networks/models/kata1/kata1-zhizi-b28c512nbt-muonfd2.bin.gz";
    hash = "sha256-s3+aVqmxBRWaGW+bpyxTKHdvtc8wAUSV5NisilsHZUs=";
  };
  sabaki-unwrapped = pkgs.appimageTools.wrapType2 rec {
    pname = "sabaki";
    version = "0.60.3";
    src = pkgs.fetchurl {
      url = "https://github.com/SabakiHQ/Sabaki/releases/download/v${version}/sabaki-v${version}-linux-x64.AppImage";
      hash = "sha256-c9Q3HuMaf5ijEeafhZuckm0/XZk0UaFD9LU1AwuG58I=";
    };
    extraPkgs = pkgs: with pkgs; [ libxshmfence ];
  };
  sabaki-icon = pkgs.fetchurl {
    url = "https://raw.githubusercontent.com/SabakiHQ/Sabaki/950c5d9f6b4eeb0d9090aff6fe91c42b0221632e/logo.png";
    hash = "sha256-P5DKX+ecTCPN8p4D4BXeObP+TKSOc4Fi+sGmoJ6KLjw=";
  };
  sabaki-config = (pkgs.formats.json { }).generate "settings.json" {
    "engines.list" = [
      {
        name = "GnuGo";
        path = pkgs.lib.getExe pkgs.gnugo;
        args = "--mode gtp";
      }
      {
        name = "KataGo";
        path = pkgs.lib.getExe pkgs.katago;
        args = "gtp -model ${neural-network} -config ${katago-config}";
      }
    ];
    "view.show_menubar" = false;
  };
  sabaki = pkgs.writeShellApplication {
    name = "sabaki";
    runtimeInputs = [ pkgs.jq ];
    text = ''
      config="''${XDG_CONFIG_HOME:-$HOME/.config}/Sabaki"
      settings="$config/settings.json"
      mkdir -p "$config"
      if [[ -f "$settings" ]] && merged=$(jq -s '.[0] * .[1]' "$settings" ${sabaki-config}); then
        printf '%s\n' "$merged" > "$settings"
      else
        cat ${sabaki-config} > "$settings"
      fi
      exec ${sabaki-unwrapped}/bin/sabaki "$@"
    '';
  };
  sabaki-desktop = pkgs.makeDesktopItem {
    name = "sabaki";
    desktopName = "Sabaki";
    exec = "sabaki %U";
    icon = "sabaki";
    comment = "Elegant goban";
    categories = [ "Game" ];
  };
in
pkgs.symlinkJoin {
  name = "sabaki";
  paths = [
    sabaki
    sabaki-desktop
  ];
  postBuild = ''
    install -Dm644 ${sabaki-icon} \
      $out/share/icons/hicolor/256x256/apps/sabaki.png
  '';
}
