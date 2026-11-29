# SPDX-FileCopyrightText: 2023-2026 Dom 'shymega' Rodriguez <shymega@shymega.org.uk>
#
# SPDX-License-Identifier: GPL-3.0-only
{
  lib,
  hostRoles,
  ...
}:
with lib; {
  options.nixfigs.meta.rolesEnabled = mkOption {
    default = hostRoles;
    type = with types; listOf str;
  };
}
