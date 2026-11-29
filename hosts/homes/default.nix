# SPDX-FileCopyrightText: 2023-2026 Dom 'shymega' Rodriguez <shymega@shymega.org.uk>
#
# SPDX-License-Identifier: GPL-3.0-only
{inputs, ...}: let
  inherit (inputs) self;
  inherit (import ../../nix-support/systems.nix {inherit inputs self;}) genPkgs;
  inherit (inputs.home-manager.lib) homeManagerConfiguration;
  genConfiguration = _hostname: {
    type,
    hostPlatform,
    username,
    ...
  }: let
    lib = inputs.nixpkgs.lib.extend (
      _final: _prev:
        {
          inherit (inputs.home-manager.lib) hm;
        }
        // (import "${self}/lib" {
          pkgs = genPkgs hostPlatform [];
          inherit self inputs;
        })
    );
  in
    homeManagerConfiguration {
      pkgs = genPkgs hostPlatform [];
      modules = with inputs; [
        "${self}/src/homes/${username}@${hostPlatform}"
        sops-nix.homeManagerModules.default
        nix-doom-emacs-unstraightened.hmModule
        nix-index-database.hmModules.nix-index
      ];
      extraSpecialArgs = {
        hostType = type;
        inherit
          inputs
          username
          self
          lib
          hostPlatform
          ;
        libx = lib;
      };
    };
in
  inputs.nixpkgs.lib.mapAttrs genConfiguration (
    inputs.nixpkgs.lib.filterAttrs (_: host: host.type == "home-manager") self.hosts
  )
