{ config, lib, ... }:
let
  cfg = config.hardware.uconsole.aio;
  opt = import ../../../lib/opt.nix lib;
in
{
  config = lib.mkIf cfg.lora.enable {
    hardware.raspberry-pi.config = {
      cm4 = {
        base-dt-params.spi = opt true "on";
        dt-overlays.spi1-1cs = {
          enable = lib.mkDefault true;
          params = { };
        };
      };
      cm5.dt-overlays.spi1-1cs = {
        enable = lib.mkDefault true;
        params = { };
      };
    };
  };
}
