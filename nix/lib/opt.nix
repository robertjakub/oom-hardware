# config.txt option helper for hardware.raspberry-pi.config entries:
# produces { enable; value; } wrapped in mkDefault so hosts can override.

lib: enable: value: {
  enable = lib.mkDefault enable;
  value = lib.mkDefault value;
}
