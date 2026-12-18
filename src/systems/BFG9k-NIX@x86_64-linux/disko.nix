# SPDX-FileCopyrightText: 2023-2026 Dom 'shymega' Rodriguez <shymega@shymega.org.uk>
#
# SPDX-License-Identifier: GPL-3.0-only
#
# Declarative reference for BFG9k-NIX's disk layout. Not wired into
# `imports`; run manually before install with:
#   nix run github:nix-community/disko -- --mode disko ./disko.nix
#
# Replace the `REPLACE_ME_*` by-id paths below with the real
# `/dev/disk/by-id/...` identifiers (`ls -l /dev/disk/by-id/`) before running.
{
  disko.devices = {
    disk = {
      os = {
        type = "disk";
        device = "/dev/disk/by-id/REPLACE_ME_OS_DISK";
        content = {
          type = "gpt";
          partitions = {
            boot = {
              size = "2G";
              type = "8300";
              label = "BOOT";
              content = {
                type = "filesystem";
                format = "ext4";
                mountpoint = "/boot";
              };
            };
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
              label = "OS_CRYPTO";
              content = {
                type = "luks";
                name = "OS_CRYPTO";
                settings.allowDiscards = true;
                content = {
                  type = "zfs";
                  pool = "ztank";
                };
              };
            };
          };
        };
      };

      data = {
        type = "disk";
        device = "/dev/disk/by-id/REPLACE_ME_DATA_DISK";
        content = {
          type = "gpt";
          partitions = {
            luks = {
              size = "100%";
              type = "8309";
              label = "DATA";
              content = {
                type = "luks";
                name = "DATA";
                settings.allowDiscards = true;
                content = {
                  type = "zfs";
                  pool = "zdata";
                };
              };
            };
          };
        };
      };
    };

    zpool = {
      ztank = {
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
          "crypt/nixos" = {
            type = "zfs_fs";
            options.canmount = "off";
          };
          "crypt/nixos/local" = {
            type = "zfs_fs";
            options.canmount = "off";
          };
          "crypt/nixos/local/root" = {
            type = "zfs_fs";
            mountpoint = "/";
            options.canmount = "on";
          };
          "crypt/nixos/local/nix-store" = {
            type = "zfs_fs";
            mountpoint = "/nix";
            options.canmount = "on";
          };
          "crypt/nixos/local/guix-store" = {
            type = "zfs_fs";
            mountpoint = "/gnu";
            options.canmount = "on";
          };
          "crypt/nixos/safe" = {
            type = "zfs_fs";
            options.canmount = "off";
          };
          "crypt/nixos/safe/persist" = {
            type = "zfs_fs";
            mountpoint = "/persist";
            options.canmount = "on";
          };
          "crypt/nixos/safe/var-store" = {
            type = "zfs_fs";
            mountpoint = "/var";
            options.canmount = "on";
          };
        };
      };

      zdata = {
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
          "crypt/shared" = {
            type = "zfs_fs";
            options.canmount = "off";
          };
          "crypt/shared/nixos-config" = {
            type = "zfs_fs";
            mountpoint = "/etc/nixos";
            options.canmount = "on";
          };
          "crypt/shared/virtual" = {
            type = "zfs_fs";
            mountpoint = "/data/VMs";
            options.canmount = "on";
          };
          "crypt/shared/ai" = {
            type = "zfs_fs";
            mountpoint = "/data/AI";
            options.canmount = "on";
          };
          "crypt/shared/dev" = {
            type = "zfs_fs";
            mountpoint = "/data/Development";
            options.canmount = "on";
          };
          "crypt/shared/games" = {
            type = "zfs_fs";
            mountpoint = "/data/Games";
            options.canmount = "on";
          };
          "crypt/shared/homes" = {
            type = "zfs_fs";
            options.canmount = "off";
          };
          "crypt/shared/homes/nixos" = {
            type = "zfs_fs";
            mountpoint = "/home";
            options.canmount = "on";
          };
          "crypt/shared/homes/atuin" = {
            type = "zfs_fs";
            options.canmount = "off";
          };
          "crypt/shared/homes/atuin/nixos" = {
            type = "zfs_fs";
            options.canmount = "off";
          };
          "crypt/shared/homes/atuin/nixos/linux" = {
            type = "zfs_volume";
            size = "4G";
            content = {
              type = "filesystem";
              format = "ext4";
            };
          };
        };
      };
    };
  };
}
