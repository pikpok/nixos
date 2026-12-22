{
  imports = [
    # Include the results of the hardware scan.
    ./hardware-configuration.nix
    ./home.nix
    ../../modules/base-linux.nix
    ../../modules/user.nix
    ../../modules/shell.nix
    ../../modules/avahi.nix
    ./mpd.nix
    ./snapcast.nix
    ./mosquitto.nix
    ./home-assistant.nix
    ./samba.nix
    # ./photoprism.nix
    ./immich.nix
    ./traefik.nix
    ./puls.nix
    ./wireguard.nix
    ./backup.nix
    ./intel-gpu.nix
    ./grafana.nix
    ./actual.nix
    ./matrix.nix
    ./postgres.nix
    ./teslamate.nix
    ./nextcloud.nix
    ./monitoring.nix
    ./n8n.nix
    ./ntfy.nix
    ./scrutiny.nix
    ./hermes.nix
    ./orca-dev.nix
  ];

  # Use the systemd-boot EFI boot loader.
  boot.loader.systemd-boot.enable = true;
  boot.loader.systemd-boot.configurationLimit = 5;
  boot.loader.efi.canTouchEfiVariables = true;

  # Enable the OpenSSH daemon.
  services.openssh.enable = true;

  hardware.enableRedistributableFirmware = true;

  system.stateVersion = "24.11";
}
