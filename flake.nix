{
  description = "Home Manager configuration";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-unstable";
    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    flake-utils.url = "github:numtide/flake-utils";
    mac-app-util.url = "github:hraban/mac-app-util";
    peon-ping.url = "github:PeonPing/peon-ping";
    superpowers = {
      url = "github:obra/superpowers";
      flake = false;
    };
    dms = {
      url = "github:AvengeMedia/DankMaterialShell";
    };
  };

  outputs = { nixpkgs, home-manager, flake-utils, mac-app-util, peon-ping, superpowers, dms, ... }:
    {
      homeConfigurations = {
        "pirackr@work" = home-manager.lib.homeManagerConfiguration {
          pkgs = import nixpkgs {
            system = "aarch64-darwin";
            config = {
              allowUnfree = true;
              allowUnfreePredicate = _: true;
            };
            overlays = [
              (final: prev: {
                peon-ping = peon-ping.packages.aarch64-darwin.default;
              })
            ];
          };
          modules = [
            mac-app-util.homeManagerModules.default
            peon-ping.homeManagerModules.default
            ./modules/common.nix
            ./users/work.nix
          ];
          extraSpecialArgs = {
            inherit nixpkgs superpowers;
            };
          };

        "dev@container" = home-manager.lib.homeManagerConfiguration {
          pkgs = import nixpkgs {
            system = "aarch64-linux";
            config = {
              allowUnfree = true;
              allowUnfreePredicate = _: true;
            };
          };
          modules = [
            ./users/container.nix
          ];
          extraSpecialArgs = {
            inherit nixpkgs superpowers;
          };
        };

        "pirackr@home" = home-manager.lib.homeManagerConfiguration {
          pkgs = import nixpkgs {
            system = "x86_64-linux";
            config = {
              allowUnfree = true;
              allowUnfreePredicate = _: true;
            };
          };
          modules = [
            ./modules/common.nix
            ./users/home.nix
          ];
          extraSpecialArgs = {
            inherit nixpkgs superpowers dms;
          };
        };
      };
    } // flake-utils.lib.eachDefaultSystem (system:
      let
        pkgs = nixpkgs.legacyPackages.${system};
      in
      {
        devShells.default = pkgs.mkShell {
          buildInputs = with pkgs; [
            # Add development tools here
          ];
        };
      });
}
