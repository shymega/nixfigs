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
  address = "FREYR-LINUX.rnet.rodriguez.org.uk";
  hostname = "FREYR-LINUX";
  hostPlatform = "x86_64-linux";
  hostRoles = [
    "workstation"
    "gaming"
    "personal"
  ];
  embedHm = true;
  hardwareModules = with inputs; [
    hardware.nixosModules.gpd-win-max-2-2023
  ];
  extraModules = [
    {environment.systemPackages = [inputs.nixpkgs.legacyPackages.${hostPlatform}.sbctl];}
  ];
  pubkey = "";
  remoteBuild = true;
  deployable = true;
}
