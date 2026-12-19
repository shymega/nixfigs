# SPDX-FileCopyrightText: 2023-2026 Dom 'shymega' Rodriguez <shymega@shymega.org.uk>
#
# SPDX-License-Identifier: GPL-3.0-only
{pkgs, ...}: {
  imports = [../bootstrap-common.nix];

  # CachyOS kernel provides zfs_cachyos for installer ZFS support.
  boot.kernelPackages = pkgs.cachyosKernels.linuxPackages-cachyos-latest;
  networking.hostId = "0b0f1c12";

  nixfigs.installer = {
    isoImage.enable = true;
    netbootImage.enable = true;
  };
  nixfigs.images.iso.enable = true;

  services = {
    xserver.enable = true;
    desktopManager.plasma6.enable = true;
    displayManager.sddm = {
      enable = true;
      settings = {
        Autologin.User = "installer";
        Autologin.Session = "plasma";
      };
    };
  };

  users.users.installer.initialHashedPassword = "";
}
