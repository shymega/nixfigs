# SPDX-FileCopyrightText: 2023-2026 Dom 'shymega' Rodriguez <shymega@shymega.org.uk>
#
# SPDX-License-Identifier: GPL-3.0-only
# Build definitions for SD images and ISO images
{
  self,
  inputs,
  ...
}: let
  inherit (inputs.nixpkgs.lib) hasAttrByPath filterAttrs;
in {
  builds = {
    sdImages = with builtins;
      mapAttrs (_: v: v.config.system.build.sdImage) (
        filterAttrs (_: v: hasAttrByPath ["config" "system" "build" "sdImage"] v) self.nixosConfigurations
      );
    isoImages = with builtins;
      mapAttrs (_: v: v.config.system.build.isoImage) (
        filterAttrs (
          _: v: hasAttrByPath ["config" "system" "build" "isoImage"] v
        )
        self.nixosConfigurations
      );
    netbootImages = with builtins;
      mapAttrs (_: v: v.config.system.build.netbootRamdisk) (
        filterAttrs (
          _: v: hasAttrByPath ["config" "system" "build" "netbootRamdisk"] v
        )
        self.nixosConfigurations
      );
  };
}
