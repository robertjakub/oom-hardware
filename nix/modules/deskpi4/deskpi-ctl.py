"""DeskPi Pro controller daemon.

Replaces the upstream DeskPi C tools (pwmFanControl / safeCutOffPower)
and speaks their wire protocol over the kit's CH340 serial line:

  - b"pwm_NNN\\0"      target fan speed in percent, 3 digits
  - b"power_off\\0"    shutdown in progress, kit cuts power on button press
  - reads b"poweroff"  MCU double-press power button -> clean shutdown

Serial line: 9600 8N1, raw, no flow control.
"""

import os
import subprocess
import sys
import termios
import time

THERMAL_ZONE = "/sys/class/thermal/thermal_zone0/temp"


def open_port(dev):
    """Open the serial line raw at 9600 8N1, no flow control."""
    fd = os.open(dev, os.O_RDWR | os.O_NOCTTY)
    attrs = termios.tcgetattr(fd)
    attrs[0] = 0  # iflag: raw
    attrs[1] = 0  # oflag: raw
    attrs[2] = termios.CS8 | termios.CLOCAL | termios.CREAD  # cflag: 8N1
    attrs[3] = 0  # lflag: raw
    attrs[4] = termios.B9600
    attrs[5] = termios.B9600
    attrs[6][termios.VMIN] = 0
    attrs[6][termios.VTIME] = 10  # reads wait up to 1s for the MCU
    termios.tcsetattr(fd, termios.TCSANOW, attrs)
    return fd


def read_temp():
    with open(THERMAL_ZONE) as f:
        return int(f.read()) // 1000


def load_curve(path):
    """Load (temp, speed) pairs, one pair per line, ascending by temp."""
    curve = []
    with open(path) as f:
        for line in f:
            parts = line.split()
            if parts:
                curve.append((int(parts[0]), int(parts[1])))
    return sorted(curve)


def band(curve, temp):
    """Return (speed, floor) of the temperature band temp is in."""
    speed, floor = 0, 0
    for t, s in curve:
        if temp >= t:
            speed, floor = s, t
        else:
            break
    return speed, floor


def fan(dev, curve_path):
    """Fan daemon: apply the curve, honor the MCU power button."""
    curve = load_curve(curve_path)
    fd = open_port(dev)
    last_floor = 0
    while True:
        # the MCU sends "poweroff" on a double-press of the power button
        if b"poweroff" in os.read(fd, 128):
            subprocess.run(["sync"])
            subprocess.run(["systemctl", "poweroff"])
        temp = read_temp()
        speed, floor = band(curve, temp)
        # upstream hysteresis: drop the band floor once the temperature
        # fell 10% below it, which turns the fan off below the first band
        if last_floor and temp < last_floor - last_floor // 10:
            last_floor = 0
        # upstream keeps re-sending the current band's speed every loop
        # while the temperature is above the band floor
        if last_floor == 0 or temp > last_floor:
            os.write(fd, ("pwm_%03d\0" % speed).encode())
            last_floor = floor
        time.sleep(1)


def power_off(dev):
    """Signal the kit continuously so the button can cut power."""
    fd = open_port(dev)
    while True:
        os.write(fd, b"power_off\0")
        time.sleep(0.2)


def main():
    args = sys.argv[1:]
    if args and args[0] == "fan" and len(args) == 3:
        fan(args[1], args[2])
    elif args and args[0] == "power-off" and len(args) == 2:
        power_off(args[1])
    else:
        raise SystemExit("usage: deskpi-ctl fan DEV CURVE | power-off DEV")


if __name__ == "__main__":
    main()
