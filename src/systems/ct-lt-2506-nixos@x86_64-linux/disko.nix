# SPDX-FileCopyrightText: 2023-2026 Dom 'shymega' Rodriguez <shymega@shymega.org.uk>
#
# SPDX-License-Identifier: GPL-3.0-only
#
# Declarative reference for ct-lt-2506-nixos's disk layout. Not wired into
# `imports`; run manually before install with:
#   nix run github:nix-community/disko -- --mode disko ./disko.nix
#
# Replace the `REPLACE_ME_*` by-id path below with the real
# `/dev/disk/by-id/...` identifier (`ls -l /dev/disk/by-id/`) before running.
{
  disko.devices = {
    disk = {
      main = {
        type = "disk";
        device = "/dev/disk/by-id/REPLACE_ME_MAIN_DISK";
        content = {
          type = "gpt";
          partitions = {
            esp = {
              size = "2G";
              type = "EF00";
              label = "ESP";
              content = {
                type = "filesystem";
                format = "vfat";
                mountpoint = "/boot/efi";
                mountOptions = [
                  "fmask=0022"
                  "dmask=0022"
                ];
              };
            };
            luks = {
              size = "100%";
              type = "8309";
              label = "NIXOS";
              content = {
                type = "luks";
                name = "NIXOS";
                settings.allowDiscards = true;
                content = {
                  type = "zfs";
                  pool = "tank";
                };
              };
            };
          };
        };
      };
    };

    zpool = {
      tank = {
        type = "zpool";
        rootFsOptions = {
          acltype = "posixacl";
          canmount = "off";
          compression = "lz4";
          dnodesize = "auto";
          normalization = "formD";
          relatime = "on";
          xattr = "sa";
        };
        datasets = {
          "crypt" = {
            type = "zfs_fs";
            options.canmount = "off";
          };
          "crypt/linux" = {
            type = "zfs_fs";
            options.canmount = "off";
          };
          "crypt/linux/nixos" = {
            type = "zfs_fs";
            options.canmount = "off";
          };
          "crypt/linux/nixos/local" = {
            type = "zfs_fs";
            options.canmount = "off";
          };
          "crypt/linux/nixos/local/root" = {
            type = "zfs_fs";
            mountpoint = "/";
            options.canmount = "on";
          };
          "crypt/linux/nixos/local/nix-store" = {
            type = "zfs_fs";
            mountpoint = "/nix";
            options.canmount = "on";
          };
          "crypt/linux/nixos/safe" = {
            type = "zfs_fs";
            options.canmount = "off";
          };
          "crypt/linux/nixos/safe/persist" = {
            type = "zfs_fs";
            mountpoint = "/persist";
            options.canmount = "on";
          };
          "crypt/linux/nixos/safe/var-store" = {
            type = "zfs_fs";
            mountpoint = "/var";
            options.canmount = "on";
          };
          "crypt/linux/nixos/safe/nixos-config" = {
            type = "zfs_fs";
            mountpoint = "/etc/nixos";
            options = {
              canmount = "on";
              exec = "off";
            };
          };
          "crypt/shared" = {
            type = "zfs_fs";
            options.canmount = "off";
          };
          "crypt/shared/dev" = {
            type = "zfs_fs";
            mountpoint = "/home/domrodriguez/projects";
            options.canmount = "on";
          };
          "crypt/shared/virtual" = {
            type = "zfs_fs";
            mountpoint = "/home/domrodriguez/projects/virtual";
            options.canmount = "on";
          };
          "crypt/shared/home-domrodriguez" = {
            type = "zfs_fs";
            mountpoint = "/home/domrodriguez";
            options.canmount = "on";
          };
        };
      };
    };
  };
}
