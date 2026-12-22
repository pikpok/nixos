# Orca dev container

`containers.orca-dev` (`../orca-dev.nix`) runs `orca serve` as the
unprivileged user `dev`. It is persistent, with state under
`/var/lib/nixos-containers/orca-dev`, and has no sudo and no copied
credentials. Container uids map to Domino's `1610612736`–`1610678271`, so `dev`
is host uid `1610613736`.

- **Container:** `10.233.0.2`. Orca listens only on the container's
  `127.0.0.1:6768`, with Domino forwarding `192.168.100.7:6768` to it.
- **Logins:** `dev` accepts the Hermes key and the owner's GitHub key
  (`inputs.ssh-keys`), with no passwords.
  - Hermes: `ssh -i <hermes-orca-domino key> dev@10.233.0.2`, from Domino.
- **Tools:** Orca, git, Claude Code and Codex are built in. Anything else goes
  through Domino's nix-daemon. `dev` is in `allowed-users` only, never
  `trusted-users`, and `nixpkgs` is pinned to Domino's revision.

  ```sh
  nix shell nixpkgs#nodejs_24 nixpkgs#pnpm   # for one session
  nix profile install nixpkgs#gh             # kept, on PATH in Orca terminals
  nix profile upgrade --all                  # update
  ```

  Unfree packages need `NIXPKGS_ALLOW_UNFREE=1 nix … --impure`. The profile
  lives in `/nix/var/nix/profiles/per-user/dev`, so Domino's GC keeps it.

## Direct access from LAN or routed WireGuard

Use `192.168.100.7:6768` as the remote endpoint. Domino's
`orca-proxy.socket` listens only on that IPv4 address. The activated proxy
enters the container's network namespace to connect to Orca on loopback.
Any client with a TCP path to this address can reach Orca under existing
routing and firewall rules. Pairing is still required.

For a new pairing, run this from the Mac and paste the resulting credential
into **Settings → Remote Orca Servers → Add server**. Keep the link private.

```sh
ssh -t -J root@192.168.100.7 dev@10.233.0.2 orca pair --address 192.168.100.7
```

## SSH tunnel fallback on the Mac

Port 6768 is already in use on the Mac. Forward local port 16768 to
port 6768 in the container.

```sh
# 1. On the Mac, keep this tunnel to dev open (Domino is the jump host):
ssh -N -L 127.0.0.1:16768:127.0.0.1:6768 -J root@192.168.100.7 dev@10.233.0.2
# 2. Create a link as dev. It is a credential: paste it, don't keep it.
ssh -t -J root@192.168.100.7 dev@10.233.0.2 orca pair --address 127.0.0.1
```

Then in Orca, go to **Settings → Remote Orca Servers → Add server** and paste
the link. The paired endpoint must match the Mac end of the tunnel,
`127.0.0.1:16768`. If the link advertises port 6768, change the endpoint
to port 16768 before connecting.

To revoke, run `orca pair devices` and
`orca pair revoke <id>` as `dev`.

## Logins inside (once, as dev)

`claude` (then `/login`), `codex login --device-auth`, and git credentials as
needed (for example, `nix profile install nixpkgs#gh` then `gh auth login`).

## Update Orca, Codex and Claude Code

All three packages come from `github:numtide/llm-agents.nix` with its own pinned
nixpkgs. Domino uses Numtide’s signed cache alongside the default Nix cache.
From the repository root, run `nix flake update llm-agents` and review
`flake.lock` before rebuilding Domino.

Use `bin/orca` for CLI commands. `bin/orca-ide` launches the GUI.
Do not upgrade the server in place. From the repository root on Domino,
run `nixos-rebuild switch --flake .#domino` and then run
the smoke test below.

## Smoke test after deploy

Connect with a paired client at `192.168.100.7:6768` from the LAN and again
over routed WireGuard. On Domino, check `ss -ltn sport = :6768` for the single
listener at that address. Check the container from the Mac with the following command.

```sh
ssh -J root@192.168.100.7 dev@10.233.0.2 'systemctl --user is-active orca-server &&
  orca status --json >/dev/null && orca --version &&
  nix shell nixpkgs#hello -c hello'
```

## Rollback

- Run `nixos-rebuild switch --rollback`, or drop `./orca-dev.nix` from
  `default.nix`. State is kept.
- To delete it completely:
  `rm -rf /var/lib/nixos-containers/orca-dev /nix/var/nix/{profiles,gcroots}/per-container/orca-dev`.
