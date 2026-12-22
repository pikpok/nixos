{
  config,
  lib,
  ...
}: {
  sops.secrets."borgmatic" = {
    sopsFile = ../../secrets/${config.networking.hostName}/borgmatic.env;
    format = "dotenv";
  };

  systemd.services."borgmatic" = {
    overrideStrategy = "asDropin";
    serviceConfig.EnvironmentFile = "/run/secrets/borgmatic";
  };

  services.borgmatic = {
    enable = true;
    # env variables are not present when doing config check at buildtime
    enableConfigCheck = false;
    configurations = {
      nas = {
        keep_daily = 7;
        keep_monthly = 6;
        # retry transient failures (e.g. DNS blips) instead of failing the run;
        # backoff is retry_num * retry_wait seconds (5m, 10m, 15m)
        retries = 3;
        retry_wait = 300;
        source_directories = [
          "/mnt/nas"
        ];
        exclude_patterns = [
          "/mnt/nas/Time-Machine"
        ];
        repositories = [
          {
            path = "$\{HETZNER_NAS_REPO_PATH\}";
            label = "hetzner";
          }
        ];
        healthchecks = {
          ping_url = "$\{HEALTHCHECKS_NAS_PING_URL\}";
        };
      };
      domino = {
        keep_daily = 7;
        keep_monthly = 6;
        retries = 3;
        retry_wait = 300;
        source_directories = [
          "/var/lib"
          "/home/pikpok"
        ];
        exclude_patterns = [
          "/var/lib/containers"
          "/home/pikpok/.cache"
          "sh:/var/lib/nixos-containers/orca-dev/home/dev/.cache"
          "sh:/var/lib/nixos-containers/orca-dev/home/dev/.yarn/berry/cache"
          "sh:/var/lib/nixos-containers/orca-dev/home/dev/dev/**/node_modules"
          "sh:/var/lib/nixos-containers/orca-dev/home/dev/orca/workspaces/**/node_modules"
        ];
        repositories = [
          {
            path = "$\{HETZNER_DOMINO_REPO_PATH\}";
            label = "hetzner";
          }
        ];
        postgresql_databases = lib.mkIf config.services.postgresql.enable [
          {
            name = "all";
            username = "postgres";
            pg_dump_command = "${config.services.postgresql.package}/bin/pg_dumpall";
          }
        ];
        mariadb_databases = lib.mkIf config.services.mysql.enable [
          {
            name = "all";
            username = "root";
            mariadb_dump_command = "${config.services.mysql.package}/bin/mariadb-dump";
            mariadb_command = "${config.services.mysql.package}/bin/mariadb";
            format = "sql";
          }
        ];
        healthchecks = {
          ping_url = "$\{HEALTHCHECKS_DOMINO_PING_URL\}";
        };
      };
    };
  };
}
