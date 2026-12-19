# SPDX-FileCopyrightText: 2023-2026 Dom 'shymega' Rodriguez <shymega@shymega.org.uk>
#
# SPDX-License-Identifier: GPL-3.0-only
{mkHost, ...}:
mkHost rec {
  type = "nixos";
  hostname = "DZR-BUSY-LIGHT";
  hostPlatform = "armv6l-linux";
  buildPlatform = "x86_64-linux";
  hostRoles = ["minimal"];
  baseModules = [];
  hardwareModules = [];
  extraModules = [
  ];
  # 1Password (Personal vault): id_dzrodriguez@DZR-BUSY-LIGHT
  pubkey = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAICAh7U1RDF1mSk62J6efyKW8dNbE69taEQl3sqeDmoP1";
  embedHm = false;
  remoteBuild = false;
  deployable = true;
  enableFoundationModules = false;
}
