# DeskPi Pro support for Raspberry Pi 4 / CM4.
#
# The kit hangs two USB devices off the Pi:
#   - CH340 USB-serial (1a86:7523): the fan controller and the
#     power-cut circuit both listen on this line (`/dev/deskPi`)
#   - ASM1153 USB-SATA bridge (174c:55aa): the internal SSD(s)
#
# This module replaces the upstream C tools with a small python daemon
# (`deskpi-ctl`, same wire protocol) and wires up the fan curve, power
# button, safe power-off, TRIM, LEDs and USB host mode.

{
  config,
  lib,
  pkgs,
  ...
}:
let
  inherit (lib) mkDefault;

  cfg = config.hardware.deskpi4;

  # the kit's USB-serial line, provisioned by the udev rule below
  device = "/dev/deskPi";

  # config.txt option helper ({ enable; value; } with mkDefault)
  opt = import ../../lib/opt.nix lib;

  # native replacement for the upstream C tools; same serial protocol
  deskpi-ctl = pkgs.writers.writePython3 "deskpi-ctl" {
    flakeIgnore = [ "E501" ];
  } (builtins.readFile ./deskpi-ctl.py);

  # the curve as consumed by deskpi-ctl: "temp speed" per line
  curveFile = pkgs.writeText "deskpi-fan-curve" (
    lib.concatMapStrings ({ temp, speed }: "${toString temp} ${toString speed}\n") cfg.fanCurve
  );

  # bind the symlink to the kit's physical USB port when set
  portMatch = if cfg.usbPortPath == null then "" else ''KERNELS=="${cfg.usbPortPath}", '';
in
{
  options.hardware.deskpi4 = {
    usbPortPath = lib.mkOption {
      type = lib.types.nullOr lib.types.str;
      default = null;
      description = ''
        Physical USB port path of the kit's CH340 (KERNELS match, e.g.
        "1-1.2:1.0"). Set it so other CH340 adapters on the bus cannot
        steal the /dev/deskPi symlink. Discover with:
        `udevadm info -a -n /dev/deskPi | grep KERNELS`.
      '';
    };

    fanCurve = lib.mkOption {
      type = lib.types.listOf (
        lib.types.submodule {
          options = {
            temp = lib.mkOption {
              type = lib.types.int;
              description = "Temperature in C at which this band applies.";
            };
            speed = lib.mkOption {
              type = lib.types.ints.between 0 100;
              description = "Fan speed in percent for this band.";
            };
          };
        }
      );
      default = [
        {
          temp = 40;
          speed = 0;
        }
        {
          temp = 50;
          speed = 50;
        }
        {
          temp = 65;
          speed = 75;
        }
        {
          temp = 75;
          speed = 100;
        }
      ];
      description = ''
        Fan curve: ascending (temp, speed) bands; the daemon keeps
        re-sending the current band's speed like the upstream tool.
      '';
    };
  };

  # 1st rule: /dev/deskPi symlink, and tag the device so systemd
  # starts the fan service the moment it appears (no boot race).
  # 2nd rule: enable TRIM (unmap) through the ASM1153 bridge.
  services.udev.extraRules = ''
    ACTION=="add", ${portMatch}ATTRS{idVendor}=="1a86", ATTRS{idProduct}=="7523", SUBSYSTEM=="tty", SYMLINK+="deskPi", TAG+="systemd", ENV{SYSTEMD_WANTS}+="deskpi.service"
    ACTION=="add|change", ATTRS{idVendor}=="174c", ATTRS{idProduct}=="55aa", SUBSYSTEM=="scsi_disk", ATTR{provisioning_mode}="unmap"
  '';

  # Keeps signalling `power_off` over the serial line from
  # shutdown.target until the final kill, so the kit cuts power when
  # the button is pressed. Runs outside the normal dependency graph
  # (DefaultDependencies=no), is skipped on reboot (conflicts); the
  # infinite timeout is load-bearing — the signal must keep flowing.
  systemd.services."deskpi-safe-shut" = {
    description = "DeskPi Safe-Shutdown Service";
    after = [ "shutdown.target" ];
    before = [ "final.target" ];
    wantedBy = [ "shutdown.target" ];
    conflicts = [ "reboot.target" ];
    unitConfig = {
      ConditionPathExists = device;
      DefaultDependencies = "no";
    };
    serviceConfig = {
      Type = "oneshot";
      ExecStart = "${deskpi-ctl}/bin/deskpi-ctl power-off ${device}";
      TimeoutSec = "infinity";
    };
  };

  # udev starts this unit when the CH340 (fan controller) appears;
  # bindsTo stops it when the device disappears again — the daemon
  # never re-opens a stale serial fd, so without the binding a replug
  # would leave it spinning uselessly.
  systemd.services."deskpi" = {
    description = "DeskPi PWM Control Fan Service";
    after = [ "dev-deskPi.device" ];
    bindsTo = [ "dev-deskPi.device" ];
    unitConfig = {
      ConditionPathExists = device;
    };
    serviceConfig = {
      Type = "simple";
      ExecStart = "${deskpi-ctl}/bin/deskpi-ctl fan ${device} ${curveFile}";
      Restart = "on-failure";
      RestartSec = "5s";
    };
  };

  # config.txt bits (hardware.raspberry-pi.config):
  hardware.raspberry-pi.config = {
    pi4 = {
      base-dt-params = {
        # the kit reuses the on-board LEDs; keep kernel triggers off them
        act_led_trigger = opt true "none";
        pwr_led_trigger = opt true "none";
      };
      # USB host mode for the kit's ports/bridge (upstream DeskPi setup)
      options.otg_mode = opt true "1";
      dt-overlays.dwc2 = {
        enable = mkDefault true;
        params.dr_mode = opt true "host";
      };
    };
    all = {
      # don't spam the console with DT debug (countermands uc.configtxt)
      options.dtdebug = opt false true;
    };
  };
}
