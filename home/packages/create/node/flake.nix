{
  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable-small";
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

            nodejs
            typescript-language-server
            vscode-langservers-extracted
            superhtml
          ];
        };
      };
  };
}
