{ pkgs }:
let
  inherit (pkgs) lib;
  # A GNOME Shell extension made of one extension.js, as a package that
  # home-manager's programs.gnome-shell.extensions takes, which also installs
  # it. extraCommands put anything else, such as a command, in the package
  gnomeExtension =
    {
      pname,
      uuid,
      name,
      description,
      extension,
      extraCommands ? "",
      meta ? { },
    }:
    let
      metadata = (pkgs.formats.json { }).generate "metadata.json" {
        inherit uuid name description;
        # The shell refuses extensions that don't list its version
        shell-version = [ (lib.versions.major pkgs.gnome-shell.version) ];
      };
    in
    pkgs.runCommand pname
      {
        inherit meta;
        passthru.extensionUuid = uuid;
      }
      ''
        install -Dm644 ${metadata} $out/share/gnome-shell/extensions/${uuid}/metadata.json
        install -Dm644 ${extension} $out/share/gnome-shell/extensions/${uuid}/extension.js
        ${extraCommands}
      '';
in
{
  sabaki = import ./sabaki.nix { inherit pkgs; };
  sing = pkgs.writeShellApplication {
    name = "sing";
    runtimeInputs = with pkgs; [
      yt-dlp
      jq
      (mpv.override { scripts = [ mpvScripts.mpris ]; })
    ];
    text = builtins.readFile ./sing.sh;
  };
  create =
    let
      systemLock = builtins.fromJSON (builtins.readFile ../flake.lock);
      lock = (pkgs.formats.json { }).generate "flake.lock" {
        nodes = {
          nixpkgs = systemLock.nodes.${systemLock.nodes.root.inputs.nixpkgs};
          root.inputs.nixpkgs = "nixpkgs";
        };
        root = "root";
        version = 7;
      };
    in
    pkgs.writeShellApplication {
      name = "create";
      runtimeEnv = {
        languages = ./create;
        inherit lock;
      };
      runtimeInputs = with pkgs; [
        git
        direnv
        go
        nodejs
        cargo
      ];
      text = builtins.readFile ./create/create.sh;
    };
  # safe.py, as the safe command and as a Nautilus extension
  safe = pkgs.runCommand "safe" { meta.mainProgram = "safe"; } ''
    install -Dm755 ${
      pkgs.replaceVars ./safe.py {
        python3 = lib.getExe pkgs.python3;
        gocryptfs = lib.getExe' pkgs.gocryptfs "gocryptfs";
        zenity = lib.getExe pkgs.zenity;
      }
    } $out/bin/safe
    mkdir -p $out/share/nautilus-python/extensions
    ln -s $out/bin/safe $out/share/nautilus-python/extensions/safe.py
  '';
  # cloud.sh, as the cloud command, and cloud.js, as a GNOME Shell extension:
  # its toggle in Quick Settings. Its service is in home/gnome.nix
  cloud =
    let
      command = pkgs.writeShellApplication {
        name = "cloud";
        runtimeInputs = with pkgs; [
          rclone
          jq
          networkmanager # nmcli
          util-linux # mountpoint
          systemd # systemctl
        ];
        text = builtins.readFile ./cloud/cloud.sh;
      };
    in
    gnomeExtension {
      pname = "cloud";
      uuid = "cloud@local";
      name = "Cloud";
      description = "Mount and unmount Cloud from Quick Settings";
      extension = pkgs.replaceVars ./cloud/cloud.js { cloud = lib.getExe command; };
      extraCommands = "install -Dm755 ${lib.getExe command} $out/bin/cloud";
      meta.mainProgram = "cloud";
    };
  # A Proton VPN toggle in Quick Settings, as a GNOME Shell extension
  proton-vpn-toggle = gnomeExtension {
    pname = "proton-vpn-toggle";
    uuid = "proton-vpn@aura";
    name = "Proton VPN";
    description = "Connect and disconnect Proton VPN from Quick Settings";
    extension = ./proton-vpn.js;
  };
  earthpaper = pkgs.writeShellApplication {
    name = "earthpaper";
    runtimeEnv.ids = ./earthpaper/earthpaper.json;
    runtimeInputs = with pkgs; [
      jq
      curl
    ];
    text = builtins.readFile ./earthpaper/earthpaper.sh;
  };
  rizzlefetch = pkgs.writeShellApplication {
    name = "rizzlefetch";
    runtimeInputs = with pkgs; [
      toilet
      gawk
    ];
    text = builtins.readFile ./rizzlefetch.sh;
  };
  preview = pkgs.writeShellApplication {
    name = "preview";
    runtimeInputs = with pkgs; [
      bat
      lsd
      file
    ];
    text = builtins.readFile ./preview.sh;
  };
  system = pkgs.writeShellApplication {
    name = "system";
    runtimeInputs = with pkgs; [
      curl
      dix
      git
      jq
    ];
    text = builtins.readFile ./system.sh;
  };
}
