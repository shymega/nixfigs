# SPDX-FileCopyrightText: 2023-2026 Dom 'shymega' Rodriguez <shymega@shymega.org.uk>
#
# SPDX-License-Identifier: GPL-3.0-only
{
  mkHost,
  inputs,
  ...
}:
mkHost {
  type = "nixos";
  hostname = "bootstrap-aarch64-plasma";
  hostPlatform = "aarch64-linux";
  hostRoles = ["installer"];

  baseModules = with inputs; [sops-nix.nixosModules.default];
  pubkey = null;
  embedHm = false;
  remoteBuild = false;
  deployable = false;
  enableFoundationModules = false;
}
