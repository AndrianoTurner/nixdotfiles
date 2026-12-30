{
  config,
  inputs,
  modulesPath,
  repoRoot,
  ...
}: {
  imports = [
    inputs.disko.nixosModules.disko
    ./disko.nix
    "${modulesPath}/profiles/qemu-guest.nix"
    "${repoRoot}/modules/nixos/common"
    "${repoRoot}/modules/nixos/users/andriano"
    "${repoRoot}/modules/nixos/optional/systemd-boot.nix"
    "${repoRoot}/modules/nixos/optional/docker.nix"
  ];

  nixpkgs.hostPlatform = "x86_64-linux";
  networking = {
    hostName = "inu";
    useDHCP = false;
    usePredictableInterfaceNames = false;
    interfaces.eth0.ipv4.addresses = [
      {
        address = "172.16.20.67";
        prefixLength = 20;
      }
    ];
    defaultGateway = {
      address = "172.16.16.1";
      interface = "eth0";
    };
    nameservers = ["172.16.0.101"];
  };
  services.qemuGuest.enable = true;

  boot.initrd = {
    network = {
      enable = true;
      ssh = {
        enable = true;
        port = 2222;
        hostKeys = ["/etc/secrets/initrd/ssh_host_ed25519_key"];
        authorizedKeys = config.users.users.andriano.openssh.authorizedKeys.keys;
        extraConfig = ''
          DisableForwarding yes
          ForceCommand /bin/systemd-tty-ask-password-agent --watch
        '';
      };
    };
    systemd.extraBin.systemd-tty-ask-password-agent = "${config.boot.initrd.systemd.package}/bin/systemd-tty-ask-password-agent";
  };

  services.openssh = {
    enable = true;
    settings = {
      PasswordAuthentication = false;
      KbdInteractiveAuthentication = false;
      PermitRootLogin = "no";
    };
  };

  users.users.andriano.linger = true;
  home-manager.users.andriano = import ./home.nix;

  system.stateVersion = "26.11";
}
