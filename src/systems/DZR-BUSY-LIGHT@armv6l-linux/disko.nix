# SPDX-FileCopyrightText: 2023-2026 Dom 'shymega' Rodriguez <shymega@shymega.org.uk>
#
# SPDX-License-Identifier: GPL-3.0-only
#
# Declarative reference for DZR-BUSY-LIGHT's SD card layout. Not wired into
# `imports`; the image is normally built via the sd-image module.
#
# Mirrors the sd-image layout: the Pi Zero boot ROM needs an MBR table, the
# firmware partition starts after an 8 MiB gap, and U-Boot boots extlinux.conf
# from the bootable root partition.
{
  disko.devices.disk.main = {
    type = "disk";
    device = "/dev/disk/by-id/REPLACE_ME_SD_CARD";
    content = {
      type = "table";
      format = "msdos";
      partitions = [
        {
          name = "firmware";
          part-type = "primary";
          fs-type = "fat32";
          start = "8MiB";
          end = "72MiB";
          content = {
            type = "filesystem";
            format = "vfat";
            extraArgs = ["-n" "FIRMWARE"];
            mountpoint = "/boot/firmware";
            mountOptions = ["noauto"];
          };
        }
        {
          name = "root";
          part-type = "primary";
          start = "72MiB";
          end = "100%";
          bootable = true;
          content = {
            type = "filesystem";
            format = "ext4";
            extraArgs = ["-L" "NIXOS_SD"];
            mountpoint = "/";
            mountOptions = ["noatime"];
          };
        }
      ];
    };
  };
}
