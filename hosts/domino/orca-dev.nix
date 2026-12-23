import ../../modules/orca-dev.nix {
  listen = "192.168.100.7:6768";
  extraKeys = [
    "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIFQJG+LfteRYM/T4RaSZPKM58qBc5S8m01ID3NKItzoC hermes-orca-domino"
  ];
  limits = {
    CPUQuota = "200%";
    MemoryHigh = "6G";
    MemoryMax = "7G";
  };
}
