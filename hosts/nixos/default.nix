# SPDX-FileCopyrightText: 2023-2026 Dom 'shymega' Rodriguez <shymega@shymega.org.uk>
#
# SPDX-License-Identifier: GPL-3.0-only
{
  inputs,
  self,
  ...
}: let
  inherit (import ../../nix-support/systems.nix {inherit inputs self;}) genPkgs genCrossPkgs;
  genConfiguration = hostname: {
    address,
    baseModules,
    buildPlatform,
    deployable,
    embedHm,
    enableFoundationModules,
    extraModules,
    hardwareModules,
    hostPlatform,
    hostRoles,
    overlays,
    pubkey,
    type,
    username,
    ...
  }: let
    lib = inputs.nixpkgs.lib.extend (
      _final: _prev:
        (import "${self}/lib" {
          pkgs = genPkgs hostPlatform overlays;
          inherit self inputs;
        })
        // {
          inherit (inputs.home-manager.lib) hm;
        }
    );
  in
    inputs.nixpkgs.lib.nixosSystem rec {
      pkgs =
        if buildPlatform == hostPlatform
        then genPkgs hostPlatform overlays
        else genCrossPkgs buildPlatform hostPlatform overlays;
      modules =
        baseModules
        ++ (with inputs; [
          "${self}/src/systems/${hostname}@${hostPlatform}"
        ])
        ++ (lib.optionals enableFoundationModules [
          "${self}/src/modules/core"
          "${self}/src/modules/nixos"
          "${self}/src/modules/nixos/installer"
        ])
        ++ extraModules
        ++ hardwareModules
        ++ (lib.optionals embedHm [
          inputs.home-manager.nixosModules.home-manager
          {
            home-manager = {
              backupFileExtension = "hm.bak";
              useGlobalPkgs = true;
              useUserPackages = true;
              users.${username} = "${self}/src/homes/${username}@${hostPlatform}";
              extraSpecialArgs = {
                inherit
                  deployable
                  embedHm
                  hostPlatform
                  hostRoles
                  hostname
                  inputs
                  lib
                  self
                  username
                  ;
                libx = lib;
              };
            };
          }
        ]);
      specialArgs = {
        hostAddress = address;
        hostType = type;
        inherit lib;
        system = hostPlatform;
        inherit
          deployable
          embedHm
          hostPlatform
          hostRoles
          hostname
          inputs
          pubkey
          self
          username
          ;
        libx = lib;
      };
    };
in
  inputs.nixpkgs.lib.mapAttrs genConfiguration (
    inputs.nixpkgs.lib.filterAttrs (_: host: host.type == "nixos") self.hosts
  )
