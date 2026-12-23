{lib, ...}: {
  nix.gc.options = lib.mkForce "--delete-older-than 14d";
  services.journald.settings.Journal.SystemMaxUse = "1G";

  # Only disposable deployment files belong here, never rollback backups.
  systemd.tmpfiles.rules = ["d /var/cache/domino-updates 0700 root root 14d"];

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
