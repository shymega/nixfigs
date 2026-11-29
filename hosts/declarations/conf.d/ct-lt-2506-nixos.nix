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
  username = "domrodriguez";
  hostname = "ct-lt-2506-nixos";
  hostPlatform = "x86_64-linux";
  hostRoles = [
    "work"
    "workstation"
  ];
  hardwareModules = [inputs.hardware.nixosModules.common-cpu-intel];
  extraModules = [
    {environment.systemPackages = [inputs.nixpkgs.legacyPackages.${hostPlatform}.sbctl];}
    inputs.nixfigs-secrets-work.system
  ];
  pubkey = "";
  embedHm = true;
  remoteBuild = true;
  deployable = false;
}
