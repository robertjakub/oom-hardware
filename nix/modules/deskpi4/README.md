# DeskPi Pro module

> [!NOTE]
> The DeskPi Pro is a hardware kit that converts a standard Raspberry Pi 4
> into a compact desktop system, adding a front power button, active cooling,
> additional ports and USB3-attached 2.5" or M.2 SATA SSD storage.

## Features

| Feature | Implementation |
| --- | --- |
| PWM fan control | `deskpi.service` drives the fan over the kit's internal USB-serial line. Declarative curve (`hardware.deskpi4.fanCurve`); default: off below 50 °C, 50% at 50–65 °C, 75% at 65–75 °C, 100% at 75 °C and above. |
| Power button | Double-press at runtime triggers a clean shutdown; after shutdown the button removes power. |
| TRIM support | The ASM1153 USB-SATA bridge is configured with `provisioning_mode=unmap`, allowing `fstrim` to reach the internal SSD. |
| LEDs | Kernel triggers for the ACT and PWR LEDs are disabled. |

The native `deskpi-ctl` daemon replaces the upstream C tools and speaks their
wire protocol (`pwm_NNN`, `power_off`, `poweroff`) — see
[`deskpi-ctl.py`](deskpi-ctl.py). It is new code: give the kit one bench run
(spin-up at each band, double-press shutdown, button power-cut) before
trusting it as your only fan control.

## Usage

Add the module to a Raspberry Pi 4 / CM4 configuration:

```nix
# flake.nix
inputs.oom-hardware.url = "github:robertjakub/oom-hardware/devel";

# configuration.nix
imports = [ inputs.oom-hardware.nixosModules.deskpi4 ];
```

## Configuration

The module activates on the kit's USB device IDs and needs no configuration.

Optional — pin the fan controller to its physical USB port, so other CH340
adapters on the bus cannot steal the `/dev/deskPi` symlink:

```bash
# discover the kit's port path on the real hardware:
udevadm info -a -n /dev/deskPi | grep KERNELS
#   KERNELS=="1-1.2:1.0"
```

```nix
hardware.deskpi4.usbPortPath = "1-1.2:1.0";
```

Custom fan curve:

```nix
hardware.deskpi4.fanCurve = [
  { temp = 40; speed = 0; }
  { temp = 55; speed = 35; }
  { temp = 70; speed = 100; }
];
```

## Design

- udev maps the kit's CH340 USB-serial converter to `/dev/deskPi` and starts
  `deskpi.service` as soon as the device appears (`ENV{SYSTEMD_WANTS}`). The
  unit is bound to the device unit (`bindsTo`), so systemd stops it when the
  device disappears and udev starts it again on re-attach.
- `deskpi.service` applies the fan curve and honors the MCU's double-press
  power-off signal; `deskpi-safe-shut.service` signals the kit continuously
  during shutdown so the button can cut power once the OS is down.

## Credits

- [DeskPi-Team/deskpi](https://github.com/DeskPi-Team/deskpi) for the kit and
  the wire protocol.
