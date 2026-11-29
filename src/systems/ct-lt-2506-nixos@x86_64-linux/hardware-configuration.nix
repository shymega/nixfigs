# SPDX-FileCopyrightText: 2023-2026 Dom 'shymega' Rodriguez <shymega@shymega.org.uk>
#
# SPDX-License-Identifier: GPL-3.0-only
{
  config,
  lib,
  ...
}: {
  imports = [./disks.nix];

  boot = {
    initrd = rec {
      availableKernelModules = [
        "xhci_pci"
        "thunderbolt"
        "nvme"
        "usb_storage"
        "sd_mod"
        "hid_apple"
        "hid_generic"
        "usbhid"
      ];
      kernelModules = availableKernelModules;
    };
    kernelModules = ["kvm-intel"];
    extraModprobeConfig = ''
      options nvidia_drm modeset=1
      options nouveau modeset=0
    '';
  };

  boot.blacklistedKernelModules = ["nouveau" "nvidiafb"];

  swapDevices = [];

  nixpkgs.hostPlatform = lib.mkDefault "x86_64-linux";
  hardware.cpu.intel.updateMicrocode = lib.mkDefault config.hardware.enableRedistributableFirmware;
}
