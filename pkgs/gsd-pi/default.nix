{
  lib,
  buildNpmPackage,
  nodejs_24,
  makeWrapper,
}: let
  package = builtins.fromJSON (builtins.readFile ./package.json);
in
  buildNpmPackage {
    pname = "gsd-pi";
    version = package.dependencies."@opengsd/gsd-pi";
    src = ./.;
    nodejs = nodejs_24;
    npmDepsHash = "sha256-E2H5lTSqhBEuXt3vjded+LwvjbvwsoU624MsA4KxSGg=";
    npmFlags = ["--ignore-scripts"];
    dontNpmBuild = true;
    nativeBuildInputs = [makeWrapper];

    installPhase = ''
      runHook preInstall
      mkdir -p "$out/lib"
      mv node_modules "$out/lib/"
      entry="$out/lib/node_modules/@opengsd/gsd-pi/dist/bootstrap.js"
      # Bootstrap creates internal @gsd links before the store becomes read-only.
      node "$entry" --version
      makeWrapper ${nodejs_24}/bin/node "$out/bin/gsd" \
        --unset PI_CODING_AGENT_DIR --add-flags "$entry"
      runHook postInstall
    '';

    meta = {
      description = "Local-first coding agent with project workflows";
      homepage = "https://github.com/open-gsd/gsd-pi";
      license = lib.licenses.mit;
      mainProgram = "gsd";
      platforms = ["x86_64-linux"];
    };
  }
