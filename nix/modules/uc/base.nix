# uConsole common boot settings (CM4/CM5)
#
# console on framebuffer, onboard audio outputs (HDMI + headphones),
# single 8250 UART so the GPS/4G serial lines behave.

{
  boot.kernelParams = [
    "8250.nr_uarts=1"
    "console=tty1"
    "snd_bcm2835.enable_hdmi=1"
    "snd_bcm2835.enable_headphones=1"
  ];
}
