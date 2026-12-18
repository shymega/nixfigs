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
  address = "SENTINEL-NIX.rnet.rodriguez.org.uk";
  hostname = "SENTINEL-NIX";
  hostPlatform = "x86_64-linux";
  hostRoles = [
    "workstation"
    "gaming"
    "personal"
  ];
  embedHm = true;
  extraModules = with inputs; [
    hardware.nixosModules.gpd-duo
    {environment.systemPackages = [nixpkgs.legacyPackages.${hostPlatform}.sbctl];}
  ];
  pubkey = "";
  remoteBuild = true;
  deployable = true;
}
