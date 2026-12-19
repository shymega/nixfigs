# SPDX-FileCopyrightText: 2023-2026 Dom 'shymega' Rodriguez <shymega@shymega.org.uk>
#
# SPDX-License-Identifier: GPL-3.0-only
{
  pkgs,
  hostname,
  ...
}: {
  imports = [
    ../modules/nixos/installer/default.nix
    ../modules/nixos/images.nix
  ];

  nixpkgs.hostPlatform.system = pkgs.stdenv.hostPlatform.system;

  nixfigs.installer = {
    enable = true;
    imageName = "nixos-bootstrap-${pkgs.stdenv.hostPlatform.system}--${hostname}";
    includeZeroTier = false;
    sshKeys = [];
    headscale = {
      enable = true;
      controlUrl = "https://headscale.example.invalid";
      inherit hostname;
    };
  };

  nixfigs.images.netboot.enable = true;

  # zfs_cachyos is selected by the installer module when the host uses the
  # CachyOS kernel; other kernels fall back to the standard ZFS package.
  system.stateVersion = "26.11";
}
