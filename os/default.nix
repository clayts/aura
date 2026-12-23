{ pkgs, style, ... }:
{
  imports = [
    ./gnome.nix
    ./hardware.nix
    ./users.nix
  ];
  networking.hostName = "aura";
  system.stateVersion = "26.11";
  environment.systemPackages = [ pkgs.hunspellDicts.en_GB-ize ];
  # enchant, which GTK apps spellcheck through, is built with hspell, a Hebrew
  # checker with its dictionary built in, so Hebrew is always offered. Swapped
  # into the built system rather than overlaid, so only enchant is rebuilt, not
  # webkitgtk and everything else that depends on it
  system.replaceDependencies.replacements = [
    {
      oldDependency = pkgs.enchant;
      newDependency = pkgs.enchant.override { withHspell = false; };
    }
  ];
  boot = {
    tmp.useTmpfs = true;
    # 7.3's webcam driver caps gain too low, leaving the picture dark. 7.4 fixes
    # it, but linuxPackages_testing's 7.4-rc2 crashes the sound driver; rc3 fixes that
    kernelPackages = pkgs.linuxPackages_latest;
    kernelParams = [
      "quiet"
      "rd.systemd.show_status=false"
      "rd.udev.log_level=3"
      "udev.log_priority=3"
    ];
    # zram is far cheaper to swap to than disk, so swap eagerly and don't read
    # ahead neighbouring pages
    kernel.sysctl = {
      "vm.swappiness" = 180;
      "vm.page-cluster" = 0;
    };
    loader = {
      systemd-boot.enable = true;
      efi.canTouchEfiVariables = true;
      timeout = 0;
    };
    plymouth = {
      enable = true;
      font =
        with style.fonts.sans;
        pkgs.runCommand "plymouth-font"
          { FONTCONFIG_FILE = pkgs.makeFontsConf { fontDirectories = [ package ]; }; }
          ''
            cp "$(${pkgs.lib.getExe' pkgs.fontconfig "fc-match"} -f '%{file}' '${name}:style=${weight}')" $out
          '';
    };
    consoleLogLevel = 0;
  };
  time.timeZone = "Europe/London";
  i18n.defaultLocale = "en_GB.UTF-8";
  console.useXkbConfig = true;
  services = {
    xserver.xkb.layout = "gb";
    avahi.nssmdns4 = true;
    ipp-usb.enable = true;
    fwupd.enable = true;
    printing.enable = true;
    upower = {
      percentageCritical = 10;
      percentageAction = 5;
      criticalPowerAction = "Suspend";
      allowRiskyCriticalPowerAction = true;
    };
    # Swap files on disk, created only once zram runs low
    swapspace.enable = true;
  };
  zramSwap = {
    enable = true;
    memoryPercent = 100;
  };
  programs = {
    # Runs AppImages like any other program, TotK Recomp's installer among them
    appimage = {
      enable = true;
      binfmt = true;
      package = pkgs.appimage-run.override {
        extraPkgs = pkgs: [ pkgs.libdecor ]; # for SDL 3
      };
    };
    nix-ld = {
      enable = true;
      # What SDL 3 games need beyond the defaults, such as the one TotK Recomp's
      # installer builds
      libraries = with pkgs; [
        vulkan-loader
        libGL
        wayland
        libxkbcommon
        libdecor
        libx11
        libxcursor
        libxext
        libxfixes
        libxi
        libxrandr
        libxscrnsaver
        libxtst
        alsa-lib
        libpulseaudio
        pipewire
        dbus
        fontconfig
        fribidi
      ];
    };
    zsh.enable = true;
    gamemode.enable = true;
    nh = {
      enable = true;
      flake = "/etc/nixos";
    };
    steam = {
      enable = true;
      remotePlay.openFirewall = true;
    };
  };
  security = {
    sudo = {
      wheelNeedsPassword = false;
      extraConfig = "Defaults:root,%wheel env_keep+=SHLVL";
    };
    # Mission Center runs nethogs from PATH to show each process's network usage,
    # which needs these capabilities
    wrappers.nethogs = {
      source = "${pkgs.nethogs}/bin/nethogs";
      capabilities = "cap_net_admin,cap_net_raw,cap_dac_read_search,cap_sys_ptrace+ep";
      owner = "root";
      group = "root";
    };
  };
  documentation.nixos.enable = false;
  nix = {
    channel.enable = false;
    settings = {
      download-buffer-size = 256 * 1024 * 1024;
      experimental-features = [
        "nix-command"
        "flakes"
      ];
    };
  };
  hardware.enableAllFirmware = true;
}
