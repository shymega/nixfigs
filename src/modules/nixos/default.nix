# SPDX-FileCopyrightText: 2023-2026 Dom 'shymega' Rodriguez <shymega@shymega.org.uk>
#
# SPDX-License-Identifier: GPL-3.0-only
{...}: {
  imports = [
    ./metadata
    ./common
    ./alarm-clock.nix
    ./images.nix
    ./restic-backup.nix
    ./restic-backup-work.nix
    ./window-managers.nix
  ];
}
