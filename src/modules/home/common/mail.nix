# SPDX-FileCopyrightText: 2023-2026 Dom 'shymega' Rodriguez <shymega@shymega.org.uk>
#
# SPDX-License-Identifier: GPL-3.0-only
{
  config ? {},
  lib,
  ...
}:
with lib;
with builtins; let
  cfg = config.nixfigs.email ? osConfig.nixfigs.email;
  enabled = cfg.enable && (cfg.accounts != []);
in {
  config = mkIf enabled {};
}
