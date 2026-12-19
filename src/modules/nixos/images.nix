# SPDX-FileCopyrightText: 2023-2026 Dom 'shymega' Rodriguez <shymega@shymega.org.uk>
#
# SPDX-License-Identifier: GPL-3.0-only
{lib, ...}:
with lib; {
  options.nixfigs.images = {
    iso.enable = mkEnableOption "ISO image package for this host";
    sd.enable = mkEnableOption "SD card image package for this host";
    netboot.enable = mkEnableOption "Netboot image package for this host";
  };
}
