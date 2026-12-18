# SPDX-FileCopyrightText: 2023-2026 Dom 'shymega' Rodriguez <shymega@shymega.org.uk>
#
# SPDX-License-Identifier: GPL-3.0-only
#
# Declarative reference for BALLISTA-NIX's disk layout. Not wired into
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
                mountpoint = "/boot";
                mountOptions = [
                  "fmask=0022"
                  "dmask=0022"
                ];
              };
            };
            swap = {
              size = "32G";
              type = "8200";
              label = "SWAP";
              content.type = "swap";
            };
            luks = {
              size = "100%";
              type = "8309";
              label = "NIXOS";
              content = {
                type = "luks";
                name = "nixos";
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

      home = {
        type = "disk";
        device = "/dev/disk/by-id/REPLACE_ME_HOME_DISK";
        content = {
          type = "gpt";
          partitions = {
            home = {
              size = "100%";
              type = "8300";
              label = "HOME";
              content = {
                type = "filesystem";
                format = "xfs";
                mountpoint = "/home";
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
          "local" = {
            type = "zfs_fs";
            options.canmount = "off";
          };
          "local/root" = {
            type = "zfs_fs";
            mountpoint = "/";
            options.canmount = "on";
            postCreateHook = "zfs snapshot tank/local/root@blank";
          };
          "local/nix" = {
            type = "zfs_fs";
            mountpoint = "/nix";
            options.canmount = "on";
          };
          "safe" = {
            type = "zfs_fs";
            options.canmount = "off";
          };
          "safe/persist" = {
            type = "zfs_fs";
            mountpoint = "/persist";
            options.canmount = "on";
          };
          "safe/log" = {
            type = "zfs_fs";
            mountpoint = "/var/log";
            options.canmount = "on";
          };
          "safe/nixos-config" = {
            type = "zfs_fs";
            mountpoint = "/etc/nixos";
            options.canmount = "on";
          };
        };
      };
    };
  };
}
