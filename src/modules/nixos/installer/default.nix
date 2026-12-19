# SPDX-FileCopyrightText: 2023-2026 Dom 'shymega' Rodriguez <shymega@shymega.org.uk>
#
# SPDX-License-Identifier: GPL-3.0-only
{
  lib,
  config,
  hostname,
  pkgs,
  inputs,
  pubkey ? null,
  ...
}: let
  cfg = config.nixfigs.installer;

  inherit (config.nixpkgs.hostPlatform) isAarch64;
  isX86_64 = config.nixpkgs.hostPlatform.isx86_64;

  hasIsoModule = cfg.isoImage.enable;
  hasSdModule = cfg.sdImage.enable;
  hasNetbootModule = cfg.netbootImage.enable;

  outputFormats =
    lib.optional hasIsoModule "iso"
    ++ lib.optional hasSdModule "sd-card"
    ++ lib.optional hasNetbootModule "netboot";
  outputFormat =
    if outputFormats == []
    then "iso"
    else lib.concatStringsSep "+" outputFormats;

  headscaleHostname =
    if cfg.headscale.hostname != null
    then cfg.headscale.hostname
    else config.networking.hostName;

  hasHeadscaleAuthKey = config.sops.secrets ? "${cfg.headscale.authKeySecret}";

  # Common packages for all architectures
  commonPackages = with pkgs; [
    zfs
    curl
    wget
    vim
    nano
    htop
    tree
    lsof
    git
    gptfdisk
    parted
    unzip
    fish
  ];

  # Architecture-specific packages
  archPackages = with pkgs;
    if isAarch64
    then [
      dtc
      ubootTools
      lshw
      smartmontools
    ]
    else if isX86_64
    then [
      dmidecode
      pciutils
      usbutils
      lshw
      smartmontools
      nvme-cli
    ]
    else [];

  headscaleJoinScript = pkgs.writeShellScript "nixfigs-headscale-join" ''
    set -eu

    auth_key_file="${config.sops.secrets.${cfg.headscale.authKeySecret}.path}"
    if [ ! -s "$auth_key_file" ] || grep -q 'REPLACE' "$auth_key_file"; then
      echo "Headscale auth key is not configured; skipping tailnet join."
      exit 0
    fi

    exec ${pkgs.tailscale}/bin/tailscale up \
      --login-server=${lib.escapeShellArg cfg.headscale.controlUrl} \
      --authkey="$(cat "$auth_key_file")" \
      --hostname=${lib.escapeShellArg headscaleHostname} \
      ${lib.optionalString cfg.headscale.acceptRoutes "--accept-routes \\"}
      ${lib.optionalString cfg.headscale.ssh "--ssh \\"}
      --accept-dns=false
  '';
in
  with lib; {
    imports = with inputs; [
      "${nixpkgs}/nixos/modules/installer/cd-dvd/installation-cd-minimal.nix"
      "${nixpkgs}/nixos/modules/installer/cd-dvd/iso-image.nix"
      "${nixpkgs}/nixos/modules/installer/sd-card/sd-image.nix"
      "${nixpkgs}/nixos/modules/installer/netboot/netboot.nix"
    ];
    options = {
      nixfigs.installer = {
        enable = mkEnableOption "Enable installer image generation";

        isoImage.enable = mkEnableOption "Enable ISO image generation";
        sdImage.enable = mkEnableOption "Enable SD card image generation";
        netbootImage.enable = mkEnableOption "Enable netboot image generation";

        imageName = mkOption {
          type = types.str;
          default = "nixos-installer-${pkgs.stdenv.hostPlatform.system}--${hostname}";
          description = "Name of the installer image";
        };

        bootMode = mkOption {
          type = types.enum [
            "bios"
            "uefi"
            "both"
          ];
          default = "both";
          description = "Boot mode support for ISO: bios, uefi, or both";
        };

        includeZeroTier = mkOption {
          type = types.bool;
          default = true;
          description = "Include ZeroTier One for network connectivity";
        };

        includeZFS = mkOption {
          type = types.bool;
          default = true;
          description = "Include ZFS support";
        };

        hostId = mkOption {
          type = types.nullOr (types.strMatching "[0-9a-fA-F]{8}");
          default = null;
          description = "ZFS host ID. Set this on hosts that enable ZFS.";
        };

        sshKeys = mkOption {
          type = types.listOf types.str;
          default = optionals (pubkey != null && pubkey != "") [pubkey];
          description = "SSH public keys to include in the installer";
        };

        sshKeySecret = mkOption {
          type = types.str;
          default = "installer-ssh-keys";
          description = "Name of the sops secret holding SSH public keys";
        };

        extraPackages = mkOption {
          type = types.listOf types.package;
          default = [];
          description = "Additional packages to include in the installer";
        };

        headscale = {
          enable = mkEnableOption "automatic Headscale join on boot";

          controlUrl = mkOption {
            type = types.str;
            default = "https://headscale.example.invalid";
            description = ''
              URL of the Headscale control server. Override this on bootstrap
              hosts with the real endpoint.
            '';
          };

          authKeySecret = mkOption {
            type = types.str;
            default = "headscale-auth-key";
            description = "Name of the sops secret holding the Headscale auth key";
          };

          hostname = mkOption {
            type = types.nullOr types.str;
            default = null;
            description = "Tailnet hostname; defaults to the host's networking.hostName";
          };

          acceptRoutes = mkOption {
            type = types.bool;
            default = true;
            description = "Accept subnet routes advertised by the tailnet";
          };

          ssh = mkOption {
            type = types.bool;
            default = true;
            description = "Enable Tailscale SSH on the joined node";
          };
        };

        # SD card specific options
        sdCard = {
          populateRootCommands = mkOption {
            type = types.lines;
            default = "";
            description = "Commands to populate the root filesystem on SD card";
          };

          populateFirmwareCommands = mkOption {
            type = types.lines;
            default = "";
            description = "Commands to populate the firmware partition on SD card";
          };

          firmwareSize = mkOption {
            type = types.int;
            default = 128;
            description = "Size of the firmware partition in MB";
          };
        };
      };
    };

    config = mkIf cfg.enable (mkMerge [
      {
        boot.supportedFilesystems = mkIf cfg.includeZFS ["zfs"];
        boot.zfs = mkIf cfg.includeZFS {
          forceImportAll = true;
          forceImportRoot = true;
          package = config.boot.kernelPackages.zfs_cachyos or pkgs.zfs;
        };
        networking.hostId = mkIf (cfg.includeZFS && cfg.hostId != null) cfg.hostId;

        # NetworkManager owns connectivity so that the flake-defined WiFi
        # profiles can be used to reach the control server before tailscaled.
        networking.useDHCP = lib.mkDefault true;
        networking.useNetworkd = lib.mkDefault false;
        systemd.network.enable = lib.mkDefault false;

        networking.networkmanager = {
          enable = lib.mkDefault true;
          ensureProfiles = {
            profiles =
              if config.sops.secrets ? network_manager_env
              then inputs.nixfigs-networks.networks.all
              else {};
            environmentFiles = optionals (config.sops.secrets ? network_manager_env) [
              config.sops.secrets.network_manager_env.path
            ];
          };
        };

        services.zerotierone = mkIf cfg.includeZeroTier {
          enable = true;
          joinNetworks = mkIf (config.sops.secrets ? "zerotier-network-id") [
            "$(cat ${config.sops.secrets."zerotier-network-id".path})"
          ];
        };

        sops = {
          defaultSopsFile = ../../../../secrets/personal/installer/config.yaml;
          secrets = {
            "zerotier-network-id" = mkIf cfg.includeZeroTier {
              mode = "0444";
              owner = "root";
              group = "root";
            };
            ${cfg.sshKeySecret} = mkIf (cfg.sshKeys == []) {
              mode = "0444";
              owner = "root";
              group = "root";
              neededForUsers = true;
            };
            network_manager_env = {
              mode = "0400";
              owner = "root";
              group = "root";
            };
            ${cfg.headscale.authKeySecret} = mkIf cfg.headscale.enable {
              mode = "0400";
              owner = "root";
              group = "root";
            };
          };
        };

        services.openssh = {
          enable = true;
          settings = {
            PasswordAuthentication = false;
            KbdInteractiveAuthentication = false;
            PermitRootLogin = "prohibit-password";
          };
        };

        users.users.installer = {
          isNormalUser = true;
          extraGroups = [
            "wheel"
            "networkmanager"
          ];
          openssh.authorizedKeys.keys = cfg.sshKeys;
          shell = pkgs.fish;
        };

        users.users.root = {
          openssh.authorizedKeys.keys = cfg.sshKeys;
        };

        # The sops key is decrypted at activation time, so it cannot be
        # embedded via authorizedKeys.keyFiles (which is read at build time).
        system.activationScripts."nixfigs-installer-ssh-keys" =
          mkIf (cfg.sshKeys == [] && (config.sops.secrets ? "${cfg.sshKeySecret}"))
          {
            deps = ["setupSecretsForUsers"];
            text = ''
              install -d -m 0700 -o installer -g users /home/installer/.ssh
              cat ${config.sops.secrets."${cfg.sshKeySecret}".path} > /home/installer/.ssh/authorized_keys
              chown installer:users /home/installer/.ssh/authorized_keys
              chmod 0600 /home/installer/.ssh/authorized_keys
              install -d -m 0700 /root/.ssh
              cat ${config.sops.secrets."${cfg.sshKeySecret}".path} > /root/.ssh/authorized_keys
              chmod 0600 /root/.ssh/authorized_keys
            '';
          };

        environment.systemPackages = commonPackages ++ archPackages ++ cfg.extraPackages;
        programs.fish.enable = true;

        console = {
          font = "Lat2-Terminus16";
          keyMap = "us";
        };

        i18n.defaultLocale = "en_US.UTF-8";
        time.timeZone = "UTC";

        nix.settings.experimental-features = [
          "nix-command"
          "flakes"
        ];

        services.getty.autologinUser = lib.mkForce "installer";

        environment.etc."issue".text = ''
          NixOS Installer (${outputFormat})
          ======================${lib.stringAsChars (_x: "=") outputFormat}

          Welcome to the NixOS bootstrap environment!

          This system includes:
          - ZFS support for advanced storage management
          - SSH access with pre-configured keys
          - NetworkManager with WiFi profiles from this flake
          ${lib.optionalString cfg.headscale.enable "- Automatic Headscale join\n          "}- Essential system administration tools

          Architecture: ${config.nixpkgs.hostPlatform.system}
          Output format: ${outputFormat}
          ${lib.optionalString (outputFormat == "iso" || lib.hasPrefix "iso" outputFormat) "Boot mode: ${cfg.bootMode}"}

          To get started:
          1. Configure your network connection
          2. Partition your disks (ZFS recommended)
          3. Mount your filesystems
          4. Install NixOS

          For help: man nixos-install

        '';

        security.sudo.wheelNeedsPassword = false;

        boot.kernelParams = mkMerge [
          (mkIf isAarch64 [
            "console=ttyS0,115200n8"
            "console=tty0"
            "earlycon"
          ])
          (mkIf isX86_64 [
            "console=ttyS0,115200n8"
            "console=tty0"
          ])
        ];

        hardware.enableAllFirmware = true;
        hardware.enableRedistributableFirmware = true;
        networking.usePredictableInterfaceNames = true;
      }

      (mkIf (cfg.headscale.enable && hasHeadscaleAuthKey) {
        services.tailscale.enable = true;
        networking.firewall = {
          trustedInterfaces = ["tailscale0"];
          allowedUDPPorts = [config.services.tailscale.port];
        };
        systemd.services.tailscaled = {
          after = ["network-online.target"];
          wants = ["network-online.target"];
        };
        systemd.services."nixfigs-headscale-join" = {
          description = "Join Headscale tailnet";
          after = [
            "network-online.target"
            "tailscaled.service"
          ];
          wants = ["network-online.target"];
          requires = ["tailscaled.service"];
          wantedBy = ["multi-user.target"];
          serviceConfig = {
            Type = "oneshot";
            RemainAfterExit = true;
            ExecStart = "${headscaleJoinScript}";
          };
        };
      })

      (mkIf hasIsoModule {
        isoImage = {
          makeEfiBootable = mkIf (cfg.bootMode == "uefi" || cfg.bootMode == "both") true;
          makeUsbBootable = mkIf (cfg.bootMode == "bios" || cfg.bootMode == "both") true;
        };
        image.fileName = cfg.imageName;
      })

      (mkIf hasSdModule {
        sdImage = {
          inherit (cfg.sdCard) populateRootCommands;
          inherit (cfg.sdCard) populateFirmwareCommands;
          inherit (cfg.sdCard) firmwareSize;
          compressImage = true;
        };
        image.fileName = cfg.imageName;
      })
    ]);
  }
