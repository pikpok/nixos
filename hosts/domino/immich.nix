{
  lib,
  pkgs,
  inputs,
  ...
}: {
  services.immich = {
    enable = true;
    package = inputs.immich-nixpkgs.legacyPackages.${pkgs.stdenv.hostPlatform.system}.immich;
    mediaLocation = "/mnt/nas/immich";
    host = "127.0.0.1";
  };

  # Avoid the one-way pgvector catalog upgrade while retaining v3 rollback.
  nixpkgs.overlays = [
    (_final: prev: {
      postgresql_18 = prev.postgresql_18.overrideAttrs (old: {
        passthru =
          old.passthru
          // {
            pkgs =
              old.passthru.pkgs
              // {
                pgvector = old.passthru.pkgs.pgvector.overrideAttrs {
                  version = "0.8.7";
                  src = prev.fetchFromGitHub {
                    owner = "pgvector";
                    repo = "pgvector";
                    tag = "v0.8.7";
                    hash = "sha256-YYXz8zqiuqYWpJwImAhMry/QTLHKOP5MzuY0Of+aflc=";
                  };
                };
              };
          };
      });
    })
  ];

  systemd.services.immich-server.serviceConfig = {
    PrivateDevices = lib.mkForce false;
  };

  users.users.immich.extraGroups = ["share" "video" "render"];
}
