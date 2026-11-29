# SPDX-FileCopyrightText: 2023-2026 Dom 'shymega' Rodriguez <shymega@shymega.org.uk>
#
# SPDX-License-Identifier: GPL-3.0-only
{
  config,
  lib,
  ...
}: let
  cfg = config.nixfigs.kanshi;
in {
  config = lib.mkIf cfg.enable {
    services.kanshi = {
      enable = true;
      settings = import ./kanshi-config.nix;
      systemdTarget = "graphical-session.target";
    };
  };
}
