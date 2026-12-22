# Orca dev container: persistent, user-namespaced, unprivileged `dev`,
# official Orca Server reachable via Domino or SSH. See ./orca-dev/README.md.
{
  pkgs,
  inputs,
  ...
}: let
  hostPkgs = pkgs;
  agents = inputs.llm-agents.packages.${pkgs.stdenv.hostPlatform.system};
  # Fixed private uid range (64Ki, above Domino's users and Podman's subuids).
  uidBase = 1610612736; # 0x60000000
  devUid = 1000;
in {
  containers.orca-dev = {
    autoStart = true;
    privateNetwork = true;
    hostAddress = "10.233.0.1";
    localAddress = "10.233.0.2";
    # Container root is an unprivileged host uid; no extra bind mounts or caps.
    privateUsers = uidBase;
    # One-time chown of the container tree into the range (needed for a fixed base).
    extraFlags = ["--private-users-ownership=chown"];

    config = {
      nixpkgs.pkgs = hostPkgs;
      system.stateVersion = "26.11";
      time.timeZone = "Europe/Warsaw";

      users.mutableUsers = false;
      # Root is only reachable from the host (`nixos-container root-login`).
      users.allowNoPasswordLogin = true;
      users.users.dev = {
        isNormalUser = true;
        uid = devUid;
        linger = true; # keeps orca-server running without a login
        openssh.authorizedKeys.keys = [
          "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIFQJG+LfteRYM/T4RaSZPKM58qBc5S8m01ID3NKItzoC hermes-orca-domino"
        ];
        # The owner's keys allow shell access as dev and SSH forwarding to Orca.
        openssh.authorizedKeys.keyFiles = [inputs.ssh-keys.outPath];
      };
      security.sudo.enable = false;

      services.openssh = {
        enable = true;
        settings = {
          PasswordAuthentication = false;
          KbdInteractiveAuthentication = false;
          PermitRootLogin = "no";
          AllowUsers = ["dev"];
        };
      };

      programs.nix-ld.enable = true;
      programs.git.enable = true;

      # Built in: Orca, git and the agents. Everything else ad hoc through the
      # host nix-daemon as an untrusted user: `nix shell nixpkgs#foo`,
      # `nix profile install nixpkgs#foo`, `nix profile upgrade --all`.
      environment.systemPackages = [agents.orca agents.claude-code agents.codex];
      nix.channel.enable = false;
      nix.settings.experimental-features = ["nix-command" "flakes"];
      nix.registry.nixpkgs.to = {
        type = "path";
        path = inputs.nixpkgs.outPath;
      };
      nix.nixPath = ["nixpkgs=${inputs.nixpkgs.outPath}"];
      # Keep dev's profile under /nix/var/nix/profiles (the host's
      # per-container dir), where Domino's GC sees it as a root.
      systemd.tmpfiles.rules = [
        "d /nix/var/nix/profiles/per-user/dev 0755 dev users - -"
        "L+ /home/dev/.nix-profile - - - - /nix/var/nix/profiles/per-user/dev/profile"
      ];

      # No --supervise: paired clients can't swap in another Orca build.
      # Loopback only: both the proxy and SSH forward here.
      systemd.user.services.orca-server = {
        wantedBy = ["default.target"];
        unitConfig.ConditionUser = "dev";
        # Nix profile first, so ad hoc tools show up in Orca's terminals.
        path = ["/home/dev/.nix-profile" "/etc/profiles/per-user/dev" "/run/wrappers" "/run/current-system/sw"];
        environment = {
          SHELL = "/run/current-system/sw/bin/bash";
          ORCA_TELEMETRY_DISABLED = "1";
        };
        serviceConfig = {
          ExecStart = "${agents.orca}/bin/orca serve --bind 127.0.0.1 --port 6768 --refuse-public --no-pairing";
          Restart = "always";
          RestartSec = 10;
          KillMode = "process";
        };
      };
    };
  };

  systemd.sockets.orca-proxy = {
    wantedBy = ["sockets.target"];
    listenStreams = ["192.168.100.7:6768"];
    socketConfig.FreeBind = true;
  };

  systemd.services.orca-proxy = {
    bindsTo = ["container@orca-dev.service"];
    after = ["container@orca-dev.service"];
    # Preserve the activation PID and host socket across exec. Connect to
    # loopback in the current container network namespace without privileges.
    script = ''
      leader="$(${pkgs.systemd}/bin/machinectl show orca-dev --property=Leader --value)"
      exec ${pkgs.util-linux.bin}/bin/nsenter --target "$leader" --net -- \
        ${pkgs.util-linux.bin}/bin/setpriv --reuid=nobody --regid=nogroup --clear-groups \
        ${pkgs.systemd}/lib/systemd/systemd-socket-proxyd 127.0.0.1:6768
    '';
  };

  # Share of the N100 (4 cores, 15 GiB, no swap).
  systemd.services."container@orca-dev".serviceConfig = {
    CPUQuota = "200%";
    MemoryHigh = "6G";
    MemoryMax = "7G";
    MemorySwapMax = "0";
    TasksMax = 4096;
    OOMPolicy = "continue";
  };

  # Domino's daemon fetches the container agents from Numtide.
  nix.settings.extra-substituters = ["https://cache.numtide.com"];
  nix.settings.extra-trusted-public-keys = ["niks3.numtide.com-1:DTx8wZduET09hRmMtKdQDxNNthLQETkc/yaX7M4qK0g="];

  # Mapped dev may use Domino's nix-daemon as an untrusted client (never
  # trusted-users). The daemon names the peer vu-orca-dev-1000 while the
  # container runs, else by number.
  nix.settings.allowed-users = ["vu-orca-dev-${toString devUid}" (toString (uidBase + devUid))];

  # Outbound internet for git, npm and the agents.
  networking.nat.internalInterfaces = ["ve-orca-dev"];
}
