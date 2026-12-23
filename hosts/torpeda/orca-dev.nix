{
  imports = [
    (import ../../modules/orca-dev.nix {
      listen = "10.77.0.1:6768";
      limits = {
        CPUQuota = "150%";
        MemoryHigh = "2G";
        MemoryMax = "2560M";
      };
    })
  ];

  # Use resolved's uplink DNS, not the host-only loopback stub.
  containers.orca-dev.extraFlags = ["--resolv-conf=bind-uplink"];
  containers.orca-dev.config.networking.resolvconf.enable = false;

  # NixOS manages this veth; skip networkd's default DHCP server and NAT.
  systemd.network.networks."50-orca-dev" = {
    matchConfig.Name = "ve-orca-dev";
    linkConfig.Unmanaged = true;
  };

  systemd.sockets.orca-proxy.socketConfig.BindToDevice = "wg0";
  systemd.services."container@orca-dev" = {
    requires = ["nat.service"];
    after = ["nat.service"];
  };

  # Insert before NAT's blanket ACCEPT for internal interfaces. Block private
  # destinations even when wg0 is down and the default route would take over.
  networking.nat.extraCommands = ''
    ip6tables -w -I nixos-filter-forward -i ve-orca-dev -j DROP
    ip6tables -w -I nixos-filter-forward -o ve-orca-dev -j DROP
    iptables -w -I nixos-filter-forward -i ve-orca-dev -o wg0 -j DROP
    iptables -w -I nixos-filter-forward -i ve-orca-dev -d 10.0.0.0/8,172.16.0.0/12,192.168.0.0/16,169.254.0.0/16 -j DROP
    iptables -w -I nixos-filter-forward -o ve-orca-dev -m conntrack ! --ctstate ESTABLISHED,RELATED -j DROP
  '';
}
