{
  lib,
  stdenvNoCC,
  fetchFromGitHub,
  fetchPnpmDeps,
  pnpm_10,
  pnpmConfigHook,
  nodejs_24,
  makeWrapper,
}: let
  pnpm = pnpm_10;
in
  stdenvNoCC.mkDerivation (finalAttrs: {
    pname = "gsd-pi";
    version = "1.23.0-unstable-2026-12-12";

    src = fetchFromGitHub {
      owner = "open-gsd";
      repo = "gsd-pi";
      rev = "82665f4f19b2f83368972f51d613aa952df8fea8";
      hash = "sha256-rEkroF1hGNZiu1aGG9oxjMFDroRyb1SBYnMBSmhYPys=";
    };

    pnpmDeps = fetchPnpmDeps {
      inherit (finalAttrs) pname version src;
      inherit pnpm;
      fetcherVersion = 4;
      hash = "sha256-THgvQTMONfjcg2IVGXL1944S6nLKMF5ZosokuFVzvF8=";
    };

    nativeBuildInputs = [nodejs_24 pnpm pnpmConfigHook makeWrapper];
    env.NEXT_TELEMETRY_DISABLED = "1";

    buildPhase = ''
      runHook preBuild
      pnpm run build
      runHook postBuild
    '';

    installPhase = ''
      runHook preInstall
      gsd="$out/lib/gsd-pi"
      mkdir -p "$gsd"
      # Install only the root runtime dependencies before adding bundled workspaces.
      cp package.json pnpm-lock.yaml pnpm-workspace.yaml "$gsd/"
      pnpm --dir "$gsd" install --prod --offline --frozen-lockfile --ignore-scripts
      rm "$gsd"/pnpm-{lock,workspace}.yaml
      cp -r --parents dist pkg src/resources integrations/hermes README.md LICENSE \
        scripts/{postinstall.js,install.js,install,link-workspace-packages.cjs,lib} \
        packages/*/{dist,package.json,bin,docs,examples,README.md,CHANGELOG.md} "$gsd/"
      node "$gsd/scripts/link-workspace-packages.cjs"
      makeWrapper ${nodejs_24}/bin/node "$out/bin/gsd" \
        --unset PI_CODING_AGENT_DIR --add-flags "$gsd/dist/bootstrap.js"
      runHook postInstall
    '';

    meta = {
      description = "Local-first coding agent with project workflows";
      homepage = "https://github.com/open-gsd/gsd-pi";
      license = lib.licenses.mit;
      mainProgram = "gsd";
      platforms = ["x86_64-linux"];
    };
  })
