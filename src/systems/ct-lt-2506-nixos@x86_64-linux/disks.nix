# SPDX-FileCopyrightText: 2023-2026 Dom 'shymega' Rodriguez <shymega@shymega.org.uk>
#
# SPDX-License-Identifier: GPL-3.0-only
_: let
  userHome = "/home/domrodriguez";
in {
  boot.zfs = {
    forceImportAll = true;
    forceImportRoot = true;
  };

  fileSystems = {
    "/" = {
      device = "tank/crypt/linux/nixos/local/root";
      fsType = "zfs";
    };

    "${userHome}/projects/virtual" = {
      device = "tank/crypt/shared/virtual";
      fsType = "zfs";
      neededForBoot = true;
    };

    "${userHome}/projects" = {
      device = "tank/crypt/shared/dev";
      fsType = "zfs";
      neededForBoot = true;
    };

    "${userHome}" = {
      device = "tank/crypt/shared/home-domrodriguez";
      fsType = "zfs";
      neededForBoot = true;
    };

    "/etc/nixos" = {
      device = "tank/crypt/linux/nixos/safe/nixos-config";
      fsType = "zfs";
      options = ["noexec"];
      neededForBoot = true;
    };

    "/nix" = {
      device = "tank/crypt/linux/nixos/local/nix-store";
      fsType = "zfs";
      neededForBoot = true;
    };

    "/persist" = {
      device = "tank/crypt/linux/nixos/safe/persist";
      fsType = "zfs";
      neededForBoot = true;
    };

    "/var" = {
      device = "tank/crypt/linux/nixos/safe/var-store";
      fsType = "zfs";
      neededForBoot = true;
    };

    "${userHome}/.local/share/atuin" = {
      device = "/dev/disk/by-label/ATUIN";
      options = [
        "noexec"
        "x-systemd.automount"
      ];
      fsType = "ext4";
      neededForBoot = false;
    };

    "/boot/efi" = {
      device = "/dev/disk/by-label/ESP";
      fsType = "vfat";
      neededForBoot = false;
      options = [
        "fmask=0022"
        "dmask=0022"
      ];
    };

    "/etc/ssh" = {
      depends = ["/persist"];
      device = "/persist/etc/ssh";
      fsType = "none";
      neededForBoot = false;
      options = ["bind"];
    };

    "${userHome}/dev" = {
      depends = ["${userHome}/projects"];
      device = "${userHome}/projects";
      fsType = "none";
      neededForBoot = false;
      options = ["bind"];
    };
  };
}
