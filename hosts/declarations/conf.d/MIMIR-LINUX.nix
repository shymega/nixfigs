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
  address = "MIMIR-LINUX.rnet.rodriguez.org.uk";
  hostname = "MIMIR-LINUX";
  hostPlatform = "x86_64-linux";
  hostRoles = [
    "workstation"
    "personal"
  ];
  hardwareModules = with inputs; [
    hardware.nixosModules.lenovo-thinkpad-x220
    hardware.nixosModules.common-cpu-intel
    hardware.nixosModules.common-gpu-intel
    hardware.nixosModules.common-pc-ssd
    hardware.nixosModules.common-pc-laptop
    hardware.nixosModules.common-pc
  ];
  extraModules = [
    {environment.systemPackages = [inputs.nixpkgs.legacyPackages.${hostPlatform}.sbctl];}
  ];
  pubkey = "";
  embedHm = true;
  remoteBuild = true;
  deployable = true;
}
