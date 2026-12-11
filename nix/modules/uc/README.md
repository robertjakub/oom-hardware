# uConsole module

ClockworkPi uConsole support for NixOS.

## Usage

see [example flake](example/flake.nix)

## SD images: building

> [!TIP]
> Images use new generational bootloader for uC-CM4/5 by default.
> To keep that in your configuration, set `boot.loader.raspberry-pi.bootloader = "kernel"`.

SD image can be built with:

```
cd <flake-main-dir>
[...]
nix build .#packages.aarch64-linux.uc-cm4-sdimage
nix build .#packages.aarch64-linux.uc-cm5-sdimage
```

## First boot: WiFi connectivity

> [!WARNING]
> The image and the [example flake](example/flake.nix) ship root with the default
> password `uconsole` — it is public, this repo is. Change it immediately:
>
> ```
> # passwd
> ```
>
> Better yet, drop your key in `users.users.root.openssh.authorizedKeys.keys`
> and set `services.openssh.settings.PermitRootLogin = "prohibit-password";`

```
# systemctl start NetworkManager.service
# systemctl start sshd.service
# nmtui
[...]
```

## overlays \[WIP\]
```
clockworkpi-uconsole-cm5
  	no_rp1eth # true: disable cm5 ethernet
    no_sound_switch = # true: disable simple sound switch
    energy_full_design_uwh # default "24790000", battery capacity
    charge_full_design_uah # default "6700000", battery capacity
```

```
clockworkpi-uconsole
  	nogenet # true: disable cm4 ethernet (FIXME)
   	nopcie0 # true: disable pcie (FIXME)
    no_sound_switch = # true: disable simple sound switch
    energy_full_design_uwh # default "24790000", battery capacity
    charge_full_design_uah # default "6700000", battery capacity
```

## modules 

| Module                       | description                            |
| ---------------------------- | -------------------------------------- |
| nixosModules.uc.kernel       | custom kernel for uConsole             |
| nixosModules.uc.configtxt    | default declarative config.txt         |
| nixosModules.uc.sleep        | sleep support for uConsole             |
| nixosModules.uc.module-4g    | enable/disable uC 4G module            |

## sleep support 

> [!TIP]
> packages are also available as `oom-hardware.packages.aarch64-linux.<package>`

```
imports = [ inputs.oom-hardware.nixosModules.uc.sleep ];
services.uc-sleep.enable = true;
```

## 4G module 

```
imports = [ inputs.oom-hardware.nixosModules.uc.module-4g ];
hardware.uc-module-4g.enable = true;

# uconsole-4g [enable|disable]
```

## ToDo

- ~~4G module script~~
- kernel overlays cleanup
- documentation
- tests...

## Credits

- [ClockworkPi](https://www.clockworkpi.com/) for the uConsole hardware
- [nvmd/nixos-raspberrypi](https://github.com/nvmd/nixos-raspberrypi) for Raspberry Pi NixOS support
