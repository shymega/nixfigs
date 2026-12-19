# SPDX-FileCopyrightText: 2023-2026 Dom 'shymega' Rodriguez <shymega@shymega.org.uk>
#
# SPDX-License-Identifier: GPL-3.0-only
{
  config,
  inputs,
  pkgs,
  lib,
  ...
}: {
  nixpkgs.crossSystem = lib.systems.elaborate lib.systems.examples.raspberryPi;

  # GHC/ShellCheck cannot bootstrap on armv6l in this nixpkgs.
  nixpkgs.overlays = [
    (_final: prev: {
      shellcheck = prev.writeShellScriptBin "shellcheck" "exit 0";
      shellcheck-minimal =
        prev.writeShellScriptBin "shellcheck" "exit 0"
        // {
          compiler.bootstrapAvailable = false;
        };
    })
  ];

  imports = with inputs; [
    "${nixpkgs}/nixos/modules/installer/sd-card/sd-image.nix"
    ./minification.nix
  ];

  boot = {
    loader.grub.enable = false;
    loader.generic-extlinux-compatible.enable = true;
    consoleLogLevel = lib.mkDefault 7;
    kernelPackages = lib.mkDefault pkgs.linuxPackages_6_6;
    kernelModules = [
      "i2c-dev"
    ];
  };

  sdImage = {
    populateFirmwareCommands = let
      configTxt = pkgs.writeText "config.txt" ''
        enable_uart=1
        avoid_warnings=1

        [pi0]
        kernel=u-boot-rpi0.bin

        [pi1]
        kernel=u-boot-rpi1.bin
      '';
    in ''
      (cd ${pkgs.raspberrypifw}/share/raspberrypi/boot && cp bootcode.bin fixup*.dat start*.elf *.dtb $NIX_BUILD_TOP/firmware/)
      cp ${pkgs.ubootRaspberryPiZero}/u-boot.bin firmware/u-boot-rpi0.bin
      cp ${pkgs.ubootRaspberryPi}/u-boot.bin firmware/u-boot-rpi1.bin
      cp ${configTxt} firmware/config.txt
    '';
    populateRootCommands = ''
      mkdir -p ./files/boot
      ${config.boot.loader.generic-extlinux-compatible.populateCmd} -c ${config.system.build.toplevel} -d ./files/boot
    '';
  };

  environment.systemPackages = with pkgs; [
    libraspberrypi
    libgpiod
    gpio-utils
    i2c-tools
    nano
    tmux
    git
  ];

  networking.wireless.enable = true;
  hardware.i2c.enable = true;

  # ShellCheck cannot bootstrap on armv6l in this nixpkgs.
  systemd.services.wpa_supplicant.enableStrictShellChecks = lib.mkForce false;

  users = {
    extraGroups = {
      gpio = {};
    };
  };
  services.getty.autologinUser = "app";

  services.openssh = {
    enable = true;
    settings.PasswordAuthentication = true;
  };

  services.udev = {
    extraRules = ''
      KERNEL=="gpiochip0*", GROUP="gpio", MODE="0660"
    '';
  };
}
