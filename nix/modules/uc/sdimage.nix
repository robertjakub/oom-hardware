# uConsole SD Image Configuration
#
# Common settings for the uc-cm4/cm5 sd-image nixosConfigurations:
# generational bootloader, early console font, NetworkManager/sshd
# started manually on first boot (see README in this directory).

{
  config,
  lib,
  pkgs,
  ...
}:
{
  image.baseName =
    let
      cfg = config.boot.loader.raspberry-pi;
    in
    lib.mkOverride 40 "nixos-uc-cm${cfg.variant}";
  boot.loader.raspberry-pi.bootloader = "kernel";
  boot.consoleLogLevel = 7;
  users.users.root.initialPassword = "uconsole";
  sdImage = {
    firmwareSize = 1024;
    firmwarePartitionID = "0x2175794e";
    compressImage = false; # FIXME
    populateFirmwareCommands = ''
      ${config.boot.loader.raspberry-pi.firmwarePopulateCmd} -c ${config.system.build.toplevel} -f ./firmware
    '';
    populateRootCommands = ''
      # create with a mount point for FIRMWARE
      mkdir -p ./files/boot/firmware
      ${config.boot.loader.raspberry-pi.bootPopulateCmd} -c ${config.system.build.toplevel} -b ./files/boot
    '';
  };
  console = {
    earlySetup = true;
    font = "ter-v32n";
    packages = with pkgs; [ terminus_font ];
  };
  environment.systemPackages = with pkgs; [
    wirelesstools
    iw
    gitMinimal
  ];
  systemd.services.NetworkManager.wantedBy = lib.mkOverride 50 [ ];
  systemd.services.sshd.wantedBy = lib.mkOverride 50 [ ];
  networking.networkmanager.enable = true;
  programs.mosh.enable = true;
  services.openssh = {
    enable = true;
    settings = {
      KexAlgorithms = [
        "sntrup761x25519-sha512"
        "mlkem768x25519-sha256"
        "curve25519-sha256@libssh.org"
      ];
      KbdInteractiveAuthentication = false;
      PasswordAuthentication = true;
      PermitRootLogin = "yes"; # FIXME
      UseDns = false;
    };
  };
  system.nixos.tags =
    let
      cfg = config.boot.loader.raspberry-pi;
    in
    [ "uc-cm${cfg.variant}" ];
  system.stateVersion = config.system.nixos.release;
  system.defaultChannel = "https://nixos.org/channels/nixos-unstable";
  systemd.services."serial-getty@ttyS0".enable = false;
  nix.settings.experimental-features = [
    "nix-command"
    "flakes"
  ];
}
