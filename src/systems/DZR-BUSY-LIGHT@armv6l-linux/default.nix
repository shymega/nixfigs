# SPDX-FileCopyrightText: 2023-2026 Dom 'shymega' Rodriguez <shymega@shymega.org.uk>
#
# SPDX-License-Identifier: GPL-3.0-only
{
  lib,
  pkgs,
  modulesPath,
  pubkey,
  ...
}: {
  imports = [
    ./hardware-configuration.nix
    ./sd-image.nix
    ../../modules/nixos/images.nix
  ];
  disabledModules = [
    "${modulesPath}/profiles/all-hardware.nix"
    "${modulesPath}/profiles/base.nix"
  ];

  networking = {
    hostName = "DZR-BUSY-LIGHT";
    interfaces."wlan0".useDHCP = true;
    networkmanager.enable = lib.mkForce false;
    wireless.enable = true;
  };

  users = {
    mutableUsers = false;
    users."root".hashedPassword = "!"; # Lock account.
    users."app" = {
      isNormalUser = true;
      hashedPassword = "!";
      linger = true;
    };
    users."dzrodriguez" = {
      isNormalUser = true;
      description = "Dom RODRIGUEZ";
      hashedPassword = "!"; # No password; log in with the SSH key.
      openssh.authorizedKeys.keys = [pubkey];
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

  # dzrodriguez has no password, so sudo can't ask for one.
  security.sudo.wheelNeedsPassword = false;

  nixfigs.images.sd.enable = true;

  sdImage = {
    compressImage = true;
    firmwareSize = 64;
  };
  image.fileName = "DZR-BUSY-LIGHT.img";

  hardware = {
    # needed for wlan0 to work (https://github.com/NixOS/nixpkgs/issues/115652)
    enableRedistributableFirmware = lib.mkForce false;
    firmware = with pkgs; [raspberrypiWirelessFirmware];
  };
  system.stateVersion = "26.11";
}
