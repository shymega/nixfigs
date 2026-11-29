# SPDX-FileCopyrightText: 2023-2026 Dom 'shymega' Rodriguez <shymega@shymega.org.uk>
#
# SPDX-License-Identifier: GPL-3.0-only
#
{...}: {
  imports = [
    ./power-targets.nix
    ./network-targets.nix
    ./power-mangement.nix
    ./displaylink-watchdog.nix
  ];
}
