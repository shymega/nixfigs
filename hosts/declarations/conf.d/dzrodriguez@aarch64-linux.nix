# SPDX-FileCopyrightText: 2023-2026 Dom 'shymega' Rodriguez <shymega@shymega.org.uk>
#
# SPDX-License-Identifier: GPL-3.0-only
{mkHost, ...}:
mkHost rec {
  type = "home-manager";
  hostPlatform = "aarch64-linux";
  hostRoles = [
    "workstation"
    "gaming"
    "personal"
    "home-pc"
  ];
  username = "dzrodriguez";
}
