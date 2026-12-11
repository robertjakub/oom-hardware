# Argon ONE UP: import all feature modules.
# Each feature can be turned off individually via its `enable` option
# (services.argon-oneup.<feature>.enable).
{
  imports = [
    ./battery.nix
    ./brightness.nix
    ./fan.nix
    ./lid.nix
    ./sensors.nix
  ];
}
