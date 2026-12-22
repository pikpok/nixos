# Orca's official server-only release for Linux (orcad + its Node runtime +
# the `orca-ide` CLI), installed bit-for-bit as released. orcad verifies its own
# artifacts at startup (a content hash of the runtime and native modules must
# match the shipped .version), so the ELF files are not patched: on NixOS they
# run through an FHS loader such as programs.nix-ld. Bump `version` and both
# hashes together; the hashes are the release's orca-server-sha256sums.txt.
{
  lib,
  stdenv,
  fetchurl,
  makeWrapper,
  coreutils,
}: let
  version = "1.4.317";
  assets = {
    x86_64-linux = {
      name = "orca-server-linux-x64.tar.gz";
      # sha256 6a625498631d2b2f79b1963342effa7ef0d417858604198f5e26b19492a30711
      hash = "sha256-amJUmGMdKy95sZYzQu/6fvDUF4WGBBmPXiaxlJKjBxE=";
    };
    aarch64-linux = {
      name = "orca-server-linux-arm64.tar.gz";
      # sha256 f956f167d49c433499cbc9f3ae994ab27ba278d6cf6e57fa085dc89b373bef79
      hash = "sha256-+VbxZ9ScQzSZy8nzrplKsnuieNbPblf6CF3Imzc773k=";
    };
  };
  asset = assets.${stdenv.hostPlatform.system} or (throw "orca-server: unsupported system ${stdenv.hostPlatform.system}");
in
  stdenv.mkDerivation {
    pname = "orca-server";
    inherit version;

    src = fetchurl {
      url = "https://github.com/stablyai/orca/releases/download/v${version}/${asset.name}";
      inherit (asset) hash;
    };

    nativeBuildInputs = [makeWrapper];

    dontConfigure = true;
    dontBuild = true;
    # No patchelf, strip or shebang rewriting: any change trips orcad's check.
    dontFixup = true;

    installPhase = ''
      runHook preInstall
      mkdir -p $out/libexec/orca-server $out/bin
      cp -a . $out/libexec/orca-server/
      # The upstream launcher resolves its root with readlink/dirname; suffix
      # (not prefix) so the server and its terminals keep the caller's PATH order.
      makeWrapper $out/libexec/orca-server/bin/orca-ide $out/bin/orca-ide \
        --suffix PATH : ${lib.makeBinPath [coreutils]}
      # Orca's skills and docs call the CLI `orca`; there is no GNOME Orca here.
      ln -s orca-ide $out/bin/orca
      runHook postInstall
    '';

    # The tree must equal the release tarball, and the bundled runtime must
    # start (here through the toolchain's loader, as nix-ld does at run time).
    doInstallCheck = true;
    installCheckPhase = ''
      runHook preInstallCheck
      mkdir $TMPDIR/upstream
      tar -xzf $src -C $TMPDIR/upstream --strip-components=1
      diff -r --no-dereference $TMPDIR/upstream $out/libexec/orca-server
      export HOME=$TMPDIR
      ldso=$(cat $NIX_CC/nix-support/dynamic-linker)
      ELECTRON_RUN_AS_NODE=1 $ldso --library-path ${lib.makeLibraryPath [stdenv.cc.cc.lib]} \
        $out/libexec/orca-server/runtimes/node-*/bin/node \
        $out/libexec/orca-server/orcad/out/cli/index.js --version | tee version.txt
      grep -F ${version} version.txt
      runHook postInstallCheck
    '';

    meta = {
      description = "Orca headless runtime server (orca-ide serve); needs an FHS loader such as nix-ld";
      homepage = "https://github.com/stablyai/orca";
      license = lib.licenses.mit;
      platforms = builtins.attrNames assets;
      sourceProvenance = [lib.sourceTypes.binaryNativeCode];
      mainProgram = "orca-ide";
    };
  }
