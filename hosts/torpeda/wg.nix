{config, ...}: {
  sops.secrets."wireguard" = {
    sopsFile = ../../secrets/torpeda/wireguard.yaml;
    owner = "systemd-network";
    restartUnits = ["systemd-networkd.service"];
  };

  networking.useNetworkd = true;
  systemd.network = {
    enable = true;
    netdevs = {
      "50-wg0" = {
        netdevConfig = {
          Kind = "wireguard";
          Name = "wg0";
          MTUBytes = "1300";
        };
        wireguardConfig = {
          PrivateKeyFile = config.sops.secrets."wireguard".path;
          ListenPort = 51820;
        };
        wireguardPeers = [
          {
            PublicKey = "1P+CYgVuwcRQt9k8Ia/jVZc8f9az3L3QH9+yyZWTFS4=";
            AllowedIPs = ["10.77.0.17" "192.168.100.0/24"];
          }
          # smartphone
          {
            PublicKey = "Tzfxw9VGO8BKXcYyg+rFl/SlUQ51lngIP3J272BxXnw=";
            AllowedIPs = ["10.77.0.10"];
          }
          # ipad
          {
            PublicKey = "bXnyrsUZjseMJOG8D9i3E9YkRqt1CUoJAXXajOa6z0A=";
            AllowedIPs = ["10.77.0.12"];
          }
          {
            PublicKey = "J5e2iweoUsEaqblFyjmliXBFJLsmGYwFFyhBtAIPjyc=";
            AllowedIPs = ["10.77.0.8" "192.168.100.0/24"];
          }
          # laptop
          {
            PublicKey = "6i08L09Wv1aDlByQrIYUix+EcTYtfGeQ0btJ1CR8ZTA=";
            AllowedIPs = ["10.77.0.9"];
          }
        ];
      };
    };
    networks.wg0 = {
      matchConfig.Name = "wg0";
      address = ["10.77.0.1/24"];
      # No IPMasquerade here: networkd masquerades 10.77.0.0/24 on every egress,
      # wg0 included, so peers and Domino would only ever see 10.77.0.1.
      networkConfig.IPv4Forwarding = true;
      routes = [{Destination = "192.168.100.0/24";}];
    };
  };

  # Masquerade WireGuard clients only on their way to the internet. Traffic
  # between peers and toward the home LAN (back out wg0, to Domino) keeps its
  # 10.77.0.x source; Domino masquerades it onto the LAN itself.
  networking.nat = {
    enable = true;
    extraCommands = ''
      iptables -w -t nat -A nixos-nat-post -s 10.77.0.0/24 ! -o wg0 -j MASQUERADE
    '';
  };

  # firewall rules
  networking.firewall.allowedUDPPorts = [51820];
}
