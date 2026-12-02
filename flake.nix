{
  description = "NixOS configurations";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.05";
    nixpkgs-unstable.url = "github:NixOS/nixpkgs/nixos-unstable";
    #    flake-compat.url = "github:edolstra/flake-compat";

    nixos-hardware.url = "github:NixOS/nixos-hardware/master";

    agenix = {
      url = "github:ryantm/agenix";
      inputs.nixpkgs.follows = "nixpkgs";
      #inputs.darwin.follows = "";
    };

    vaultwarden-cli = {
      url = "github:haydonryan/vaultwarden-cli";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    dsc = {
      #url = "path:///home/eike/workspace/projects/dsc";
      url = "github:docspell/dsc";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    ds4e.url = "github:docspell/ds4e";
    webact = {
      url = "github:eikek/webact";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    ai-jail = {
      url = "github:akitaonrails/ai-jail/v3.7.1";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    ventoux = {
      url = "git+https://codeberg.org/eikek/ventoux";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs = inputs@{ self, flake-parts, nixpkgs, nixos-hardware, agenix, dsc, ds4e, webact, ai-jail, ventoux, ... }:
    flake-parts.lib.mkFlake { inherit inputs; } ({ withSystem, ... }:
      let
        defaultSystem = "x86_64-linux";

        # taken from here: https://github.com/buntec/nix-config/blob/27d463989a19eff56adc4154c86d3cda01bc8dbf/flake.nix#L74
        overlays = [
          (final: prev: {
            unstable = import inputs.nixpkgs-unstable {
              inherit (prev) system;
              config = { allowUnfree = true; };
            };
          })
          # pick packages from unstable
          (final: prev: {
            inherit (final.unstable) jetbrains scala-cli quivira immich immich-go immich-cli;
          }
          )
          self.overlays.default
          webact.overlays.default
          ds4e.overlays.default
          ventoux.overlays.default
          #dsc.overlays.default <- this makes dsc compile under 23.11 and not using nixpkgs from dsc flake
          (final: prev: {
            dsc = dsc.packages.${final.system}.default;
            ai-jail = ai-jail.packages.${final.system}.default;
          })
          (final: prev: {
            vaultwarden-cli = inputs.vaultwarden-cli.packages.${final.system}.app-bin;
          })
        ];

        pkgsBySystem = system: import nixpkgs {
          inherit system;
          inherit overlays;
          config = { allowUnfree = true; };
        };

        moreModules = [
#          ventoux.nixosModules.default
          ((import (ventoux + "/nix/module.nix")) "ventouxdemo")
        ];

        mkNixos = modules: nixpkgs.lib.nixosSystem {
          system = defaultSystem;
          specialArgs = inputs;
          modules = [{ nixpkgs.pkgs = pkgsBySystem defaultSystem; }] ++ moreModules ++ modules;
        };
        mkNixosArm = modules: nixpkgs.lib.nixosSystem {
          system = "aarch64-linux";
          specialArgs = inputs;
          modules = [{ nixpkgs.pkgs = pkgsBySystem "aarch64-linux"; }] ++ modules;
        };
      in
      {
        systems = [ defaultSystem "i686-linux" ];

        perSystem = { config, system, pkgs, ... }:
          {
            _module.args.pkgs = import nixpkgs {
              inherit system;
              overlays = [
                agenix.overlays.default
                (final: prev: { ds4e = ds4e.packages.${system}.default; })
              ] ++ overlays;
            };

            packages = (import ./pkgs) pkgs;

            devShells.default = with pkgs;
              mkShell {
                buildInputs = [ pkgs.agenix pkgs.nix pkgs.nixos-rebuild pkgs.qemu ];
                env.AGENIX_RULES = "./secrets.nix";
              };

            formatter = pkgs.nixpkgs-fmt;
          };

        flake = {
          overlays.default = final: prev: withSystem prev.stdenv.hostPlatform.system (
            { config, ... }: config.packages
          );

          nixosConfigurations.kythira = mkNixos [
            ./machines/kythira/configuration.nix
          ];

          nixosConfigurations.kalamos = mkNixos [
            ./machines/kalamos/configuration.nix
            ./machines/kalamos/monitor-int.nix
          ];

          nixosConfigurations.kalamos-amd = mkNixos [
            ./machines/kalamos/configuration.nix
            ./machines/kalamos/monitor-int.nix
          ];

          nixosConfigurations.poros = mkNixos [
            ./machines/poros/configuration.nix
            nixos-hardware.nixosModules.lenovo-thinkpad-x1-10th-gen
          ];

          nixosConfigurations.xps = mkNixos [
            ./machines/xps/configuration.nix
            nixos-hardware.nixosModules.dell-xps-13-9310
          ];

          nixosConfigurations.psara = mkNixos [
            ./machines/psara/configuration.nix
            #nixos-hardware.nixosModules.lenovo-thinkpad-x1-13th-gen
          ];

          nixosConfigurations.limnos = mkNixos [
            ./machines/limnos/configuration.nix
          ];

          nixosConfigurations.icaria = mkNixos [
            ./machines/icaria/configuration.nix
          ];

          nixosConfigurations.rpi4wch = mkNixosArm [
            ./machines/rnspi4/configuration.nix
            #            nixos-hardware.nixosModules.raspberry-pi-4
          ];
        };
      });
}
