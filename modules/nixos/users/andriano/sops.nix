{
  inputs,
  repoRoot,
  ...
}: {
  imports = [inputs.sops-nix.nixosModules.sops];

  sops = {
    defaultSopsFile = "${repoRoot}/secrets/system/shared.yaml";
    secrets.andriano-pass.neededForUsers = true;
    age = {
      keyFile = "/var/lib/sops-nix/key.txt";
      generateKey = true;
    };
  };
}
