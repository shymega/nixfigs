# SPDX-FileCopyrightText: 2023-2026 Dom 'shymega' Rodriguez <shymega@shymega.org.uk>
#
# SPDX-License-Identifier: GPL-3.0-only
{pkgs, ...}: {
  imports = [../bootstrap-common.nix];

  # No CachyOS kernel on aarch64; use the LTS (6.18) kernel with the standard ZFS
  # package for predictable driver support.
  boot.kernelPackages = pkgs.linuxPackages_6_18;
  networking.hostId = "0b0f1c14";

  nixfigs.installer = {
    sdImage.enable = true;
    netbootImage.enable = true;
  };
  nixfigs.images.sd.enable = true;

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
