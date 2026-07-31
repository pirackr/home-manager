{
  description = "Home Manager configuration";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-unstable";
    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    flake-utils.url = "github:numtide/flake-utils";

    # `inputs.nixpkgs.follows` below wherever it is safe: without it each flake
    # pinned its own nixpkgs, which meant 6 separate ~190 MiB checkouts
    # (~1.09 GiB) plus packages built twice against different stdenvs
    # (llvm/clang/apple-sdk/sbcl all appeared x2, ~1.70 GiB of duplicates).

    # mac-app-util is the one exception -- DELIBERATELY NOT following nixpkgs.
    # It is Common Lisp built via cl-nix-lite, and its Lisp deps are broken in
    # our nixpkgs rev:
    #   system-fare-quasiquote_fare-quasiquote-readtable -> compilation aborted
    # It pins an old nixpkgs (2024-11-26) where they build. Cost of leaving it
    # unfollowed: ~2 extra nixpkgs checkouts + a duplicate sbcl (~106 MiB x2).
    # Retry `inputs.nixpkgs.follows = "nixpkgs"` after a nixpkgs bump.
    mac-app-util.url = "github:hraban/mac-app-util";
    peon-ping = {
      url = "github:PeonPing/peon-ping";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    # NOTE: dms's own packages are only built when modules.hypr.installDms is
    # true (default false -- the system owns the binaries), so following here
    # costs nothing today. If you ever flip installDms, be aware dms upstream
    # tracks a newer nixpkgs than this flake and may need its own again.
    dms = {
      url = "github:AvengeMedia/DankMaterialShell";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs = { nixpkgs, home-manager, flake-utils, mac-app-util, peon-ping, dms, ... }:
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
          # No extraSpecialArgs: no module here takes an extra argument.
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
          # Only `dms` is actually consumed (modules/hypr.nix).
          extraSpecialArgs = { inherit dms; };
        };
      };
    } // flake-utils.lib.eachDefaultSystem (system:
      let
        pkgs = nixpkgs.legacyPackages.${system};
      in
      {
        devShells.default = pkgs.mkShell {
          buildInputs = [
            # NOT `with pkgs; [ home-manager ... ]` -- `home-manager` is bound as
            # an outputs argument above, and a lexical binding beats `with`, so
            # that resolves to the flake input (an attrset) and fails with
            # "Dependency is not of a valid type". Take it from the input
            # directly, which also guarantees it matches this flake's pin.
            home-manager.packages.${system}.default
            pkgs.nixpkgs-fmt
            pkgs.nixd
            pkgs.statix    # nix linter
            pkgs.deadnix   # find unused bindings
            pkgs.git-crypt
          ];
        };
      });
}
