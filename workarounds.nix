# Packages that nixpkgs has broken, with a fix for each until it has its own.
# These replace the packages everywhere in the system. Each update checks whether
# the cache has the package as it is in nixpkgs, meaning it builds again, and if
# so says its workaround can be removed from here. The cache never has unfree
# packages, so those have to be checked by hand
prev: {
  # The build looks for its copy of nvtop where cargo 1.100 puts it, which isn't
  # where the package does: https://github.com/NixOS/nixpkgs/pull/607267
  mission-center = prev.mission-center.overrideAttrs (old: {
    postPatch = old.postPatch + ''
      mkdir -p build/subprojects/magpie/src/debug/build/magpie-platform-linux
      ln -sfn ../native build/subprojects/magpie/src/debug/build/magpie-platform-linux/native
    '';
  });
  # The build checks for Python metadata named proton-vpn, but it's named
  # proton-vpn-gtk-app: https://github.com/NixOS/nixpkgs/pull/607213
  proton-vpn = prev.proton-vpn.overrideAttrs { dontCheckPythonMetadata = true; };
  # Unpacks some of the firmware from enableAllFirmware. Its gnustep-base doesn't
  # build with clang 23: https://github.com/NixOS/nixpkgs/pull/607236
  unar =
    let
      clangStdenv = prev.llvmPackages_21.stdenv;
    in
    prev.unar.override {
      inherit clangStdenv;
      gnustep-base = prev.gnustep-base.override { inherit clangStdenv; };
    };
}
