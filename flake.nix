{
  description = "Flake for oom's hardware support on NixOS";
  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    nixos-raspberrypi.url = "github:nvmd/nixos-raspberrypi/develop";
    nixos-raspberrypi.inputs.nixpkgs.follows = "nixpkgs";
  };
  outputs =
    {
      self,
      nixpkgs,
      nixos-raspberrypi,
      ...
    }@inputs:
    let
      # 64-bit only: the pkgs/modules target CM4/CM5 (aarch64)
      rpiSystems = [ "aarch64-linux" ];
      allSystems = nixpkgs.lib.systems.flakeExposed;
      forSystems = systems: f: nixpkgs.lib.genAttrs systems (system: f system);
      # te
      mkRpiPkgs =
        nixpkgs: system:
        import nixpkgs {
          inherit system;
          overlays = [ self.overlays.pkgs ];
        };
      mkLegacyPackagesFor = nixpkgs: forSystems rpiSystems (mkRpiPkgs nixpkgs);
    in
    {
      devShells = forSystems allSystems (
        system:
        let
          pkgs = nixpkgs.legacyPackages.${system};
        in
        {
          default = pkgs.mkShell {
            buildInputs = with pkgs; [
              nixfmt
            ];
          };
        }
      );

      formatter = forSystems allSystems (system: nixpkgs.legacyPackages.${system}.nixfmt);

      nixosConfigurations =
        let
          mkUcSdImage =
            {
              rpiModules,
              ucModules,
            }:
            nixos-raspberrypi.lib.nixosSystem {
              system = "aarch64-linux";
              specialArgs = inputs // {
                uC-config = self;
              };
              trustCaches = false;
              modules = [
                "${nixpkgs}/nixos/modules/profiles/base.nix"
                "${nixpkgs}/nixos/modules/installer/sd-card/sd-image.nix"
                "${nixpkgs}/nixos/modules/installer/cd-dvd/channel.nix"
                ./nix/modules/uc/sdimage.nix
              ]
              ++ rpiModules
              ++ ucModules;
            };
        in
        {
          uc-cm4-sdimage = mkUcSdImage {
            rpiModules = with nixos-raspberrypi.nixosModules; [
              raspberry-pi-4.base
              raspberry-pi-4.bluetooth
            ];
            ucModules = with self.nixosModules; [
              uc.kernel
              uc.configtxt
              uc.base
            ];
          };
          uc-cm5-sdimage = mkUcSdImage {
            rpiModules = with nixos-raspberrypi.nixosModules; [
              raspberry-pi-5.base
            ];
            ucModules = with self.nixosModules; [
              uc.kernel
              uc.configtxt
              uc.base
            ];
          };
        };

      nixosModules = {
        uc = {
          kernel = import ./nix/modules/uc/kernel.nix;
          configtxt = import ./nix/modules/uc/configtxt.nix;
          base = import ./nix/modules/uc/base.nix;
          aio = import ./nix/modules/uc/aio;
          sleep = import ./nix/modules/uc/uc-sleep.nix;
          module-4g = import ./nix/modules/uc/module-4g.nix;
        };
        deskpi4 = import ./nix/modules/deskpi4;
        argon-oneup = {
          aio = import ./nix/modules/argon-oneup;
          battery = import ./nix/modules/argon-oneup/battery.nix;
          brightness = import ./nix/modules/argon-oneup/brightness.nix;
          fan = import ./nix/modules/argon-oneup/fan.nix;
          lid = import ./nix/modules/argon-oneup/lid.nix;
          sensors = import ./nix/modules/argon-oneup/sensors.nix;
        };
      };

      overlays.pkgs = final: prev: {
        uc-sleep = final.callPackage ./nix/pkgs/uc-sleep.nix { };
        # built against the nixpkgs default kernel; the NixOS module builds
        # against the host's kernel instead
        oneUpPower = final.linuxPackages.callPackage ./nix/pkgs/oneUpPower.nix { };
      };

      legacyPackages = mkLegacyPackagesFor nixpkgs;

      packages =
        let
          sdImage = name: self.nixosConfigurations."uc-${name}-sdimage".config.system.build.sdImage;
        in
        forSystems rpiSystems (
          system:
          let
            pkgs = self.legacyPackages.${system};
          in
          {
            uc-sleep = pkgs.uc-sleep;
            oneUpPower = pkgs.oneUpPower;
            uc-cm4-sdimage = sdImage "cm4";
            uc-cm5-sdimage = sdImage "cm5";
          }
        );

    };
}
