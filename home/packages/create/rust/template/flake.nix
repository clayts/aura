{
  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
  outputs = inputs: {
    devShells =
      let
        system = "x86_64-linux";
        pkgs = import inputs.nixpkgs { inherit system; };
      in
      {
        "${system}".default = pkgs.mkShell {
          packages = with pkgs; [
            nixd
            nixfmt

            rustc
            cargo
            rustfmt
            clippy
            rust-analyzer
            taplo
            pkg-config
          ];
        };
      };
  };
}
