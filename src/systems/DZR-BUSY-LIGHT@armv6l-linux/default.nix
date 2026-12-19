# SPDX-FileCopyrightText: 2023-2026 Dom 'shymega' Rodriguez <shymega@shymega.org.uk>
#
# SPDX-License-Identifier: GPL-3.0-only
{
  lib,
  pkgs,
  config,
  modulesPath,
  ...
}: {
  imports = [
    ./hardware-configuration.nix
    ./sd-image.nix
    ../../modules/nixos/images.nix
  ];
  nixpkgs = {
    hostPlatform.system = "armv6l-linux";
    buildPlatform.system = "${pkgs.stdenv.hostPlatform.system}";
  };

  disabledModules = [
    "${modulesPath}/profiles/all-hardware.nix"
    "${modulesPath}/profiles/base.nix"
  ];

  networking = {
    hostName = "DZR-BUSY-LIGHT";
    firewall.enable = lib.mkForce false;
  };

  users = {
    mutableUsers = false;
    users."root".password = "!"; # Lock account.
    users."app" = {
      isNormalUser = true;
      password = "!";
      linger = true;
    };
    users."dzrodriguez" = {
      isNormalUser = true;
      description = "Dom RODRIGUEZ";
      password = lib.mkForce "changeme";
      linger = true;
      subUidRanges = [
        {
          startUid = 100000;
          count = 65536;
        }
      ];
      subGidRanges = [
        {
          startGid = 100000;
          count = 65536;
        }
      ];
      extraGroups = [
        "i2c"
        "disk"
        "input"
        "kvm"
        "plugdev"
        "systemd-journal"
        "wheel"
      ];
    };
  };

  nixfigs.images.sd.enable = true;

  sdImage = {
    compressImage = true;

    populateRootCommands = "";
    populateFirmwareCommands = with config.system.build; ''
      ${installBootLoader} ${toplevel} -d ./firmware
    '';
    firmwareSize = 64;
  };
  image.fileName = "DZR-BUSY-LIGHT.img";

  hardware = {
    # needed for wlan0 to work (https://github.com/NixOS/nixpkgs/issues/115652)
    enableRedistributableFirmware = pkgs.lib.mkForce false;
    firmware = with pkgs; [raspberrypiWirelessFirmware];
  };

  networking = {
    interfaces."wlan0".useDHCP = true;
    networkmanager.enable = lib.mkForce false;
    wireless = {
      enable = true;
    };
  };
  system.stateVersion = "26.11";
}
