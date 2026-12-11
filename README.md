# oom-hardware

NixOS hardware-support flake for oom's single-board computers and cases. It
provides opt-in NixOS modules and ready-made SD images for Raspberry Pi
CM4/CM5-based devices, built on top of
[nixos-raspberrypi](https://github.com/nvmd/nixos-raspberrypi).

## Supported hardware

| Model | Description | Flake module |
| --- | --- | --- |
| [uConsole](nix/modules/uc) | ClockworkPi uConsole (CM4 / CM5): patched kernel, declarative `config.txt`, GPIO accessory mux, sleep, 4G module | `uc.*` |
| [DeskPi Pro](nix/modules/deskpi4) | DeskPi Pro kit for Raspberry Pi 4 / CM4: PWM fan, power button, safe power-off, TRIM | `deskpi4` |
| [Argon ONE UP](nix/modules/argon-oneup) | Argon ONE UP laptop core system (CM5): battery, brightness, fan curve, lid switch, sensors | `argon-oneup.*` |

## Usage

Add the flake to your inputs (the `devel` branch is the active one) and
follow its inputs so only one copy of nixpkgs is evaluated:

```nix
{
  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    nixos-raspberrypi.url = "github:nvmd/nixos-raspberrypi/develop";
    nixos-raspberrypi.inputs.nixpkgs.follows = "nixpkgs";
    oom-hardware.url = "github:robertjakub/oom-hardware/devel";
    oom-hardware.inputs.nixpkgs.follows = "nixpkgs";
    oom-hardware.inputs.nixos-raspberrypi.follows = "nixos-raspberrypi";
  };
}
```

Import the modules for your hardware into the NixOS configuration. Modules
that configure firmware parameters or device trees require the
`hardware.raspberry-pi` options from `nixos-raspberrypi`; import the matching
base module first:

```nix
nixosConfigurations.uconsole = inputs.nixos-raspberrypi.lib.nixosSystem {
  system = "aarch64-linux";
  modules = [
    inputs.nixos-raspberrypi.nixosModules.raspberry-pi-5.base
    inputs.oom-hardware.nixosModules.uc.kernel
    inputs.oom-hardware.nixosModules.uc.configtxt
    inputs.oom-hardware.nixosModules.uc.base
  ];
};
```

A complete host configuration is available as
[`nix/modules/uc/example/flake.nix`](nix/modules/uc/example/flake.nix).

### SD images

Bootable SD images for the uConsole (CM4 and CM5 variants):

```console
$ nix build .#packages.aarch64-linux.uc-cm4-sdimage
$ nix build .#packages.aarch64-linux.uc-cm5-sdimage
```

See the [uConsole module README](nix/modules/uc/README.md) for first-boot
notes (WiFi, root password).

## Modules

### uConsole (`uc`)

| Module | Purpose |
| --- | --- |
| `uc.kernel` | Custom kernel with uConsole patches (panel, power, backlight, overlays) |
| `uc.configtxt` | Declarative `config.txt` defaults |
| `uc.base` | Common uConsole base configuration |
| `uc.aio` | HG AIO accessory mux: GPS, LoRa, SDR, internal USB (GPIO power/enable lines) |
| `uc.sleep` | Sleep support via the `uc-sleep` daemon |
| `uc.module-4g` | 4G module enable/disable (`uconsole-4g`) |

### DeskPi Pro (`deskpi4`)

Single module, activates on the kit's USB device IDs: declarative fan curve
(`hardware.deskpi4.fanCurve`), double-press power-off with safe power-cut,
TRIM through the ASM1153 bridge, LED trigger handling. See the
[module README](nix/modules/deskpi4/README.md).

### Argon ONE UP (`argon-oneup`)

Each feature is independently importable; `argon-oneup.aio` imports all of
them:

| Module | Purpose |
| --- | --- |
| `argon-oneup.battery` | CW2217 fuel gauge via the `oneUpPower` kernel driver, low-charge shutdown |
| `argon-oneup.brightness` | DDC/CI backlight device (`brightnessctl`-compatible) |
| `argon-oneup.fan` | Four-point firmware fan curve (`services.argon-oneup.fan.curve`) |
| `argon-oneup.lid` | GPIO 27 lid sensor as a standard `SW_LID` switch |
| `argon-oneup.sensors` | `lm-sensors` labels for CPU, RP1, fan, NVMe and battery |

See the [module README](nix/modules/argon-oneup/README.md).

## Packages

Exposed for `aarch64-linux`:

| Package | Purpose |
| --- | --- |
| `packages.aarch64-linux.uc-cm4-sdimage` | uConsole CM4 SD image |
| `packages.aarch64-linux.uc-cm5-sdimage` | uConsole CM5 SD image |
| `packages.aarch64-linux.uc-sleep` | uConsole sleep daemon |
| `packages.aarch64-linux.oneUpPower` | Argon ONE UP battery kernel module (built against the nixpkgs default kernel; the NixOS module builds against the host's kernel) |

## Repository layout

```
nix/
├── lib/       # small helpers (config.txt option helper)
├── modules/   # NixOS modules, one directory per device
│   ├── uc/           # uConsole (CM4/CM5)
│   ├── deskpi4/      # DeskPi Pro (RPi4/CM4)
│   └── argon-oneup/  # Argon ONE UP (CM5)
└── pkgs/      # package expressions
```

## Development

A dev shell with the formatter is available via `nix develop`; run
`nix fmt` to format the tree.

## Credits

- [nvmd/nixos-raspberrypi](https://github.com/nvmd/nixos-raspberrypi) — Raspberry Pi NixOS support
- [DeskPi-Team/deskpi](https://github.com/DeskPi-Team/deskpi) — DeskPi kit and wire protocol
- [JeffCurless/argon-oneup](https://github.com/JeffCurless/argon-oneup) — Argon ONE UP driver and fan curve reference
- [elmarx/nixos-argon-one-up](https://github.com/elmarx/nixos-argon-one-up) — Argon ONE UP NixOS modules
- [ClockworkPi](https://www.clockworkpi.com/) — uConsole hardware
