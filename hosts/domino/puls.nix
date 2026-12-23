{...}: {
  services.traefik.dynamicConfigOptions.http = {
    routers.puls = {
      rule = "Host(`puls.pikpok.xyz`)";
      entryPoints = ["websecure"];
      tls.certResolver = "cloudflare";
      middlewares = ["puls-private"];
      service = "puls";
    };
    middlewares.puls-private.ipAllowList.sourceRange = [
      "192.168.100.0/24"
      "10.77.0.9/32"
      "10.77.0.10/32"
      "10.77.0.12/32"
    ];
    services.puls.loadBalancer.servers = [{url = "http://127.0.0.1:8679";}];
  };
  services.nginx.virtualHosts."puls.pikpok.xyz" = {
    listen = [{addr = "127.0.0.1"; port = 8679;}];
    root = "/var/lib/puls";
    extraConfig = ''
      disable_symlinks on;
      default_type text/html;
      charset utf-8;
      add_header Cache-Control "no-store, private" always;
      add_header X-Robots-Tag "noindex, nofollow" always;
      add_header X-Content-Type-Options nosniff always;
      add_header Referrer-Policy no-referrer always;
      add_header X-DNS-Prefetch-Control off always;
      add_header Content-Security-Policy "default-src 'none'; script-src 'unsafe-inline'; script-src-attr 'none'; connect-src 'none'; worker-src 'none'; style-src 'unsafe-inline'; img-src data:; font-src data:; frame-ancestors 'none'; base-uri 'none'; form-action 'none'" always;
    '';
    locations."= /".extraConfig = "try_files /index.html =503;";
    locations."~ ^/(?<pulsSlug>[a-z][a-z0-9-]*)/?$".extraConfig = ''
      try_files /$pulsSlug.html =404;
    '';
    locations."/".return = "404";
  };
  # Only the rendered files are visible inside the nginx mount namespace.
  systemd.services.nginx.serviceConfig.BindReadOnlyPaths = [
    "/var/lib/hermes/puls-public:/var/lib/puls"
  ];
}
