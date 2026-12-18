# SPDX-FileCopyrightText: 2023-2026 Dom 'shymega' Rodriguez <shymega@shymega.org.uk>
#
# SPDX-License-Identifier: GPL-3.0-only
#
{
  lib,
  hostname,
  config,
  inputs,
  pkgs,
  ...
}: let
  isPersonal =
    hostname
    == "SENTINEL-NIX"
    || hostname == "BFG9k-NIX"
    || hostname == "PRAETOR-NIX"
    || hostname == "UAC-NIX"
    || hostname == "BALLISTA-NIX";
  isDeltaZero = hostname == "DELTA-ZERO" || hostname == "delta-zero";
in {
  imports =
    [
      ./appimage.nix
      ./bluetooth.nix
      ./fido2.nix
      ./firmware.nix
      ./inst_packages.nix
      ./kernel_params.nix
      ./keychron.nix
      ./networking.nix
      ./sops.nix
      ./specialisations.nix
      ./systemd-initrd.nix
      ./utils
      inputs.determinate.nixosModules.default
    ]
    ++ (
      if isPersonal
      then [
        ./automount.nix
        ./custom-systemd-units
        ./davmail.nix
        ./dovecot2.nix
        ./graphical.nix
        ./impermanence.nix
        ./postfix.nix
        ./steam-hardware.nix
        ./xdg.nix
      ]
      else []
    )
    ++ (
      if isDeltaZero
      then [
        ./davmail.nix
        ./dovecot2.nix
        ./postfix.nix
      ]
      else []
    );

  boot.kernelParams = ["log_buf_len=10M"];

  documentation = {
    dev.enable = true;
    man.cache.enable = true;
  };

  i18n.defaultLocale = "en_GB.UTF-8";

  networking = {
    firewall = {
      trustedInterfaces = ["tailscale0"];
      allowedUDPPorts = [config.services.tailscale.port];
    };
  };

  programs = {
    command-not-found.enable = false;
    mosh.enable = true;
    zsh.enableGlobalCompInit = false;
  };

  security = {
    sudo = {
      enable = true;
      wheelNeedsPassword = lib.mkDefault false;
    };
    pam.services = let
      inherit (lib) optionalAttrs hasSuffix;
    in
      {
        hyprlock = {};
      }
      // optionalAttrs (hasSuffix "-NIX" hostname || hasSuffix "-LINUX" hostname) {
        login.gnupg = {
          enable = true;
          noAutostart = true;
          storeOnly = true;
        };
        greetd.gnupg = {
          enable = true;
          noAutostart = true;
          storeOnly = true;
        };
      };
    pki.caCertificateBlacklist = [
      "Comodo AAA Services root"
    ];
  };

  services = {
    atd.enable = true;
    dbus.implementation = "broker";
    incron.enable = true;
    openssh = {
      enable = true;
      settings.PermitRootLogin = lib.mkDefault "no";
    };
    tailscale.enable = true;
  };

  system = {
    extraSystemBuilderCmds = ''
      ln -sv ${pkgs.path} $out/nixpkgs
    '';
  };

  systemd = {
    network.wait-online.anyInterface = false;
    services.tailscaled = {
      after = ["network-online.target"];
      wants = ["network-online.target"];
    };
  };

  services.udev.packages = let
    inherit (pkgs.stdenv.hostPlatform) system;
  in
    with pkgs;
      lib.optional (system == "x86_64-linux" || system == "aarch64-linux") [xrlinuxdriver];

  services.udev.extraRules = ''
    SUBSYSTEMS=="usb", ATTRS{idVendor}=="5548", ATTRS{idProduct}=="6670", GROUP="users", TAG+="uaccess"

    SUBSYSTEM=="usb", ACTION=="add", ATTRS{idVendor}=="1bcf", ATTR{power/autosuspend}="-1"
    ACTION=="add|change", SUBSYSTEM=="usb", ATTRS{idVendor}=="1bcf", ATTRS{idProduct}="0005", ATTR{power/autosuspend}="-1"
    ACTION=="add|change", SUBSYSTEM=="usb", ATTRS{idVendor}=="3434", ATTRS{idProduct}="01e0", ATTR{power/autosuspend}="-1"
    ACTION=="add|change", SUBSYSTEM=="usb", ATTRS{idVendor}=="25a7", ATTRS{idProduct}="fa61", ATTR{power/autosuspend}="-1"
    SUBSYSTEM=="usb", ACTION=="add|change|remove", ATTR{idVendor}=="13ba", ATTR{idProduct}="0018", SYMLINK+="currkvm", TAG+="systemd"
    ACTION=="add|change", SUBSYSTEM=="usb", ATTRS{idVendor}=="05ac", ATTRS{idProduct}="024f", ATTR{power/autosuspend}="-1"
    ACTION=="add|change", SUBSYSTEM=="usb", ATTRS{idVendor}=="5043", ATTRS{idProduct}="5c46", ATTR{power/autosuspend}="-1"
    ACTION=="add", SUBSYSTEM=="usb", ATTRS{idVendor}=="067b", ATTRS{idProduct}="2586", ATTR{authorized}="0"
    ACTION=="add", SUBSYSTEM=="usb", ATTRS{idVendor}=="27c6", ATTRS{idProduct}="0529", ATTR{authorized}="0"
    ACTION=="add", SUBSYSTEM=="usb", ATTRS{idVendor}=="05ac", ATTRS{idProduct}="0265", ATTR{authorized}="0"
    ACTION=="add|change", SUBSYSTEM=="usb", ATTRS{idVendor}=="0c45", ATTRS{idProduct}="6366", ATTR{power/autosuspend}="-1"

    SUBSYSTEM=="usb", ACTION=="add", ATTRS{idVendor}=="1bbb", MODE="0660", TAG+="uaccess"
    SUBSYSTEM=="usb", ACTION=="add", ATTRS{idVendor}=="04d2", MODE="0660", TAG+="uaccess"
    KERNEL=="uinput", SUBSYSTEM=="misc" MODE="0660", TAG+="uaccess", OPTIONS+="static_node=uinput"
    SUBSYSTEM=="usb", ACTION=="add", ATTRS{idVendor}=="35ca", MODE="0660", TAG+="uaccess"
    SUBSYSTEM=="usb", KERNEL=="hiddev[0-9]*", ATTRS{idVendor}=="35ca", MODE="0660", TAG+="uaccess"
    SUBSYSTEM=="tty", KERNEL=="ttyACM[0-9]*", ATTRS{idVendor}=="35ca", MODE="0660", TAG+="uaccess"
    SUBSYSTEM=="hidraw", KERNEL=="hidraw[0-9]*", ATTRS{idVendor}=="35ca", MODE="0660", TAG+="uaccess"
    SUBSYSTEM=="usb", ACTION=="add", ATTR{idVendor}=="3318", MODE="0660", TAG+="uaccess"
    SUBSYSTEM=="input", KERNEL=="event[0-9]*", ATTRS{idVendor}=="3318", MODE="0660", TAG+="uaccess"
    SUBSYSTEM=="sound", KERNEL=="pcmC[0-9]D[0-9]p", ATTRS{idVendor}=="3318", MODE="0660", TAG+="uaccess"
    SUBSYSTEM=="sound", KERNEL=="controlC[0-9]", ATTRS{idVendor}=="3318", MODE="0660", TAG+="uaccess"
    SUBSYSTEM=="hidraw", KERNEL=="hidraw[0-9]*", ATTRS{idVendor}=="3318", MODE="0660", TAG+="uaccess"
    SUBSYSTEM=="usb", KERNEL=="hiddev[0-9]*", ATTRS{idVendor}=="3318", MODE="0660", TAG+="uaccess"
  '';

  users.mutableUsers = false;
  programs.nix-ld.enable = true;
  programs.java.binfmt = true;
}
