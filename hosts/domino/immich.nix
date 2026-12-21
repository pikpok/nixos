{
  lib,
  pkgs,
  ...
}: {
  services.immich = {
    enable = true;
    mediaLocation = "/mnt/nas/immich";
    host = "127.0.0.1";
  };

  # Immich 3.4.3 refuses pgvector 1.x (VECTOR_VERSION_RANGE '>=0.5 <1'), and the
  # module's postgresql-setup runs `ALTER EXTENSION vector UPDATE`, a one-way
  # catalog upgrade. Keep pgvector at 0.8.7 until an Immich release with
  # immich-app/immich#34007 ("bump pgvector to v1") is in nixpkgs.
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
  warnings = lib.optional (pkgs.immich.version != "3.4.3") ''
    Immich is now ${pkgs.immich.version}: if it accepts pgvector 1.x, drop the
    pgvector 0.8.7 pin in hosts/domino/immich.nix.
  '';

  systemd.services.immich-server.serviceConfig = {
    PrivateDevices = lib.mkForce false;
  };

  users.users.immich.extraGroups = ["share" "video" "render"];
}
