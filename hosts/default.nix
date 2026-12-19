# SPDX-FileCopyrightText: 2023-2026 Dom 'shymega' Rodriguez <shymega@shymega.org.uk>
#
# SPDX-License-Identifier: GPL-3.0-only
{
  self,
  inputs,
  ...
}: let
  genPkgs = system: (import ../nix-support/systems.nix {inherit inputs self;}).genPkgs system [];
  mkHost = {
    type ? "nixos",
    address ? "${hostname}.dzr.devices.rnet.rodriguez.org.uk",
    hostname ? null,
    hostPlatform ? "x86_64-linux",
    buildPlatform ? hostPlatform,
    username ? "dzrodriguez",
    baseModules ?
      with inputs; [
        {
          environment.systemPackages = with inputs; [
            sops-nix.packages.${hostPlatform}.default
            nix-alien.packages.${hostPlatform}.nix-alien
          ];
        }
        sops-nix.nixosModules.default
        nixfigs-secrets.system
      ],
    overlays ? [],
    hostRoles ? [],
    hardwareModules ? [],
    extraModules ? [],
    pubkey ? null,
    remoteBuild ? false,
    deployable ? false,
    embedHm ? true,
    enableFoundationModules ? true,
  }: let
    inherit (inputs.nixpkgs.lib.strings) hasSuffix;
  in
    if type == "nixos"
    then
      assert (hasSuffix "linux" hostPlatform); {
        inherit
          address
          baseModules
          buildPlatform
          deployable
          embedHm
          extraModules
          hardwareModules
          hostPlatform
          hostRoles
          hostname
          overlays
          pubkey
          remoteBuild
          type
          username
          genPkgs
          enableFoundationModules
          ;
      }
    else if type == "darwin"
    then
      assert (hasSuffix "darwin" hostPlatform); {
        inherit
          address
          baseModules
          deployable
          extraModules
          hardwareModules
          hostPlatform
          hostname
          pubkey
          remoteBuild
          type
          username
          genPkgs
          ;
      }
    else if type == "home-manager"
    then
      assert username != null; {
        inherit type hostPlatform username;
      }
    else throw "unknown host type '${type}'";
in {
  inherit genPkgs mkHost;
  enabled = let
    inherit (inputs.nixpkgs.lib.filesystem) listFilesRecursive;
  in
    listFilesRecursive ./declarations/enabled.d;
}
