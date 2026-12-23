{
  description = "NixOS and Home Manager configuration for moya";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.11";
    nixpkgs-unstable.url = "github:NixOS/nixpkgs/nixos-unstable";
    nixos-hardware.url = "github:NixOS/nixos-hardware/master";
    gws = {
      url = "github:googleworkspace/cli";
      inputs.nixpkgs.follows = "nixpkgs-unstable";
    };
    claude-desktop = {
      url = "github:aaddrick/claude-desktop-debian";
      inputs.nixpkgs.follows = "nixpkgs-unstable";
    };
    home-manager = {
      url = "github:nix-community/home-manager/release-26.11";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs =
    {
      nixpkgs,
      nixpkgs-unstable,
      nixos-hardware,
      gws,
      claude-desktop,
      home-manager,
      ...
    }:
    let
      system = "x86_64-linux";
      pkgs-unstable = import nixpkgs-unstable {
        inherit system;
        config.allowUnfree = true;
      };
      claude-code = import ../../modules/home-manager/claude-code { inherit pkgs-unstable; };
      claude-desktop-pkg = claude-desktop.packages.${system}.claude-desktop-fhs;
    in
    {
      nixosConfigurations.moya = nixpkgs.lib.nixosSystem {
        inherit system;
        specialArgs = {
          inherit pkgs-unstable;
        };
        modules = [
          ./configuration.nix
          nixos-hardware.nixosModules.lenovo-thinkpad-x1-13th-gen
        ];
      };

      homeConfigurations."alethenorio" = home-manager.lib.homeManagerConfiguration {
        pkgs = import nixpkgs {
          inherit system;
          config.allowUnfree = true;
        };
        extraSpecialArgs = {
          inherit pkgs-unstable claude-code;
          claude-desktop = claude-desktop-pkg;
          # Upstream computes buildInputs with the deprecated stdenv.isLinux /
          # stdenv.isDarwin, which emits evaluation warnings. Replacing the
          # attribute keeps that expression from ever being evaluated.
          gws = gws.packages.${system}.default.overrideAttrs {
            buildInputs = [ pkgs-unstable.libsecret ];
          };
          gws-src = gws;
          dotfilesDir = "/home/alethenorio/code/dotfiles";
        };
        modules = [ ./home.nix ];
      };
    };
}
