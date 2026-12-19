# SPDX-FileCopyrightText: 2023-2026 Dom 'shymega' Rodriguez <shymega@shymega.org.uk>
#
# SPDX-License-Identifier: GPL-3.0-only
{
  mkHost,
  inputs,
  ...
}:
mkHost rec {
  type = "nixos";
  hostname = "CLOCKWORK-DT-CM4";
  hostPlatform = "aarch64-linux";
  hostRoles = ["minimal"];
  baseModules = [];
  hardwareModules = with inputs; [
    hardware.nixosModules.raspberry-pi-4
  ];
  extraModules = [];
  pubkey = "";
  embedHm = false;
  remoteBuild = false;
  deployable = false;
  enableFoundationModules = false;
}
