{
  imports = [
    (import ../../modules/orca-dev.nix {
      listen = "192.168.100.7:6768";
      extraKeys = [
        "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIFQJG+LfteRYM/T4RaSZPKM58qBc5S8m01ID3NKItzoC hermes-orca-domino"
      ];
      limits = {
        CPUQuota = "200%";
        MemoryHigh = "6G";
        MemoryMax = "7G";
      };
    })
  ];

  # Keep account-linked tools out of the private development container.
  containers.orca-dev.config.environment.etc = {
    "claude-code/managed-mcp.json".text = builtins.toJSON {mcpServers = {};};
    "codex/requirements.toml".text = ''
      mcp_servers = {}

      [features]
      apps = false
      plugins = false
    '';
  };
}
