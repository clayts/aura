{
  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    firefox-theme = {
      url = "github:rafaelmardojai/firefox-gnome-theme/master";
      flake = false;
    };
    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    zen-browser = {
      url = "github:0xc000022070/zen-browser-flake";
      inputs = {
        nixpkgs.follows = "nixpkgs";
        home-manager.follows = "home-manager";
      };
    };
    craft = {
      url = "github:clayts/craft";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    nix-index-database = {
      url = "github:nix-community/nix-index-database";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    disko = {
      url = "github:nix-community/disko/latest";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };
  outputs =
    inputs:
    let
      system = "x86_64-linux";
      pkgs = import inputs.nixpkgs {
        inherit system;
        config.allowUnfree = true;
      };
    in
    {
      nixosConfigurations.aura = inputs.nixpkgs.lib.nixosSystem {
        specialArgs = {
          inherit inputs;
          style = import ./style { inherit pkgs; };
        };
        modules = [
          ./os
          { nixpkgs.pkgs = pkgs; }
        ];
      };
      packages.${system}.install = pkgs.writeShellApplication {
        name = "install";
        runtimeEnv.flake = "${inputs.self}";
        runtimeInputs = [
          inputs.disko.packages.${system}.disko
          pkgs.git
          pkgs.mkpasswd
          pkgs.toilet
        ];
        text = builtins.readFile ./install.sh;
      };
      formatter.${system} = pkgs.nixfmt-tree;
      devShells.${system}.default = pkgs.mkShell {
        packages = with pkgs; [
          bash-language-server
          nixd
          nixfmt
          shellcheck
          vscode-langservers-extracted
          basedpyright
          ruff
          (python3.withPackages (ps: [ ps.terminaltexteffects ]))
        ];
      };
    };
}
