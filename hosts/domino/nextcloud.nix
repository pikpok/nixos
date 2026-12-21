{
  pkgs,
  config,
  ...
}: {
  services.nextcloud = {
    enable = true;
    package = pkgs.nextcloud35;
    phpPackage = pkgs.php84;
    notify_push.enable = true;
    maxUploadSize = "10G";
    hostName = "c.pikpok.xyz";
    https = true;
    database = {
      createLocally = true;
    };
    phpOptions."opcache.interned_strings_buffer" = "32";
    settings = {
      default_phone_region = "PL";
      maintenance_window_start = 1;
      trusted_proxies = [
        "127.0.0.1"
        "192.168.100.7"
        "::1"
      ];
    };
    config = {
      dbtype = "pgsql";
      dbuser = "nextcloud";
      dbname = "nextcloud";
      dbhost = "/run/postgresql";
    };
    extraApps = {
      inherit (config.services.nextcloud.package.packages.apps) notes contacts calendar tasks deck gpoddersync news mail;

      timemanager = pkgs.fetchNextcloudApp {
        url = "https://github.com/te-online/timemanager/archive/refs/tags/v0.3.29.tar.gz";
        sha256 = "sha256-3sdLeILtKcVpGN8Y3uHGLftOQVow7jgxr3YCIAKS9Nc=";
        license = "agpl3Only";
      };
    };
  };

  services.nginx.virtualHosts."${config.services.nextcloud.hostName}".listen = [
    {
      addr = "127.0.0.1";
      port = 8081;
    }
  ];

  systemd.services.nextcloud-notify_push_setup = {
    after = ["traefik.service"];
    wants = ["traefik.service"];
  };
}
