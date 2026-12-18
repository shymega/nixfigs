# SPDX-FileCopyrightText: 2023-2026 Dom 'shymega' Rodriguez <shymega@shymega.org.uk>
#
# SPDX-License-Identifier: GPL-3.0-only
#
# Declarative reference for CLOCKWORK-UC-CM4's SD card layout. Not wired into
# `imports`; the image is normally built via the sd-image module.
{
  disko.devices.disk.main = {
    type = "disk";
    device = "/dev/disk/by-id/REPLACE_ME_SD_CARD";
    content = {
      type = "gpt";
      partitions = {
        firmware = {
          size = "512M";
          type = "0700";
          label = "FIRMWARE";
          content = {
            type = "filesystem";
            format = "vfat";
            mountpoint = "/boot/firmware";
          };
        };
        root = {
          size = "100%";
          type = "8300";
          label = "NIXOS_SD";
          content = {
            type = "filesystem";
            format = "ext4";
            mountpoint = "/";
          };
        };
      };
    };
  };
}
