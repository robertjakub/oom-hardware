# Argon ONE UP module

> [!NOTE]
> The [Argon ONE UP](https://argon40.com/en-de/products/argon-one-up-cm5-laptop-core-system)
> is a laptop-style case for the Raspberry Pi CM5 with an internal battery,
> lid switch, DDC/CI display control and a firmware-driven fan.

Modules ported from [elmarx/nixos-argon-one-up](https://github.com/elmarx/nixos-argon-one-up).
Each feature is independently importable (`argon-oneup.battery`, ...);
`argon-oneup.aio` imports all of them at once. Every feature activates on
import and can be turned off via its `enable` option
(`services.argon-oneup.<feature>.enable`).

The battery and fan modules need the `hardware.raspberry-pi` options from
[nixos-raspberrypi](https://github.com/nvmd/nixos-raspberrypi); import its
Raspberry Pi 5 base module (or the CM5 equivalent) before enabling them —
enabling without it fails with an assertion.

## Features

| Feature | Implementation |
| --- | --- |
| Battery | CW2217 fuel gauge on i2c1 (addr 0x64) via the `oneUpPower` kernel driver — a `power_supply` device (`BAT0`) with automatic low-charge shutdown (`shutdownThreshold`, default 5 %, 0 disables). Enables `i2c_arm`. |
| Brightness | The internal panel is DDC/CI over HDMI; the `ddcci` kernel driver creates `/sys/class/backlight/ddcci<N>`, so `brightnessctl` works (display I2C bus configurable, default 14). |
| Fan | Four-point fan curve via the RPi firmware parameters `fan_temp0..3`/`fan_temp0..3_speed`. Default: 50/55/60/65 °C at PWM 125/175/225/255. |
| Lid | Lid sensor on GPIO 27 exposed as a standard `SW_LID` input switch via a device-tree overlay, so logind and desktops react to it. Logind lid action defaults to `lock` (the RPi 5 cannot suspend); warns about suspend actions. |
| Sensors | Installs `lm-sensors` with Argon-oriented labels (CPU, RP1, fan, NVMe, battery). |

## Usage

```nix
# flake.nix
inputs.oom-hardware.url = "github:robertjakub/oom-hardware/devel";

# NixOS configuration (CM5 host)
imports = [
  inputs.oom-hardware.nixosModules.argon-oneup.aio   # everything
  # or pick features:
  # inputs.oom-hardware.nixosModules.argon-oneup.battery
  # inputs.oom-hardware.nixosModules.argon-oneup.brightness
  # inputs.oom-hardware.nixosModules.argon-oneup.fan
  # inputs.oom-hardware.nixosModules.argon-oneup.lid
  # inputs.oom-hardware.nixosModules.argon-oneup.sensors
];
```

## Configuration

Custom fan curve (temperatures in millidegrees Celsius, PWM 0–255):

```nix
services.argon-oneup.fan.curve = [
  { temperature = 45000; speed = 100; }
  { temperature = 50000; speed = 125; }
  { temperature = 55000; speed = 175; }
  { temperature = 60000; speed = 225; }
];
```

Low-battery shutdown threshold (percent, 0–20):

```nix
services.argon-oneup.battery.shutdownThreshold = 5;
```

Display I2C bus for the DDC/CI backlight:

```nix
services.argon-oneup.brightness.bus = 14;
```

The `oneUpPower` driver is also exposed as
`packages.aarch64-linux.oneUpPower`, built against the nixpkgs default
kernel (CI/inspection only — the module builds against the host's kernel).

## Credits

- [elmarx/nixos-argon-one-up](https://github.com/elmarx/nixos-argon-one-up)
  for the modules.
- [JeffCurless/argon-oneup](https://github.com/JeffCurless/argon-oneup) for
  the `oneUpPower` driver and the fan curve reference.
