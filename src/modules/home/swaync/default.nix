# SPDX-FileCopyrightText: 2023-2026 Dom 'shymega' Rodriguez <shymega@shymega.org.uk>
#
# SPDX-License-Identifier: GPL-3.0-only
{
  config,
  lib,
  ...
}: let
  cfg = config.nixfigs.swaync;
in {
  config = lib.mkIf cfg.enable {
    services.swaync.enable = true;
  };
}
