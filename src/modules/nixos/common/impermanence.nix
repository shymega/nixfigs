# SPDX-FileCopyrightText: 2023-2026 Dom 'shymega' Rodriguez <shymega@shymega.org.uk>
#
# SPDX-License-Identifier: GPL-3.0-only
#
{
  lib,
  config,
  inputs,
  ...
}: let
  isWorkstation = host: lib.hasSuffix "-NIX" host || lib.hasSuffix "-LINUX" host;
in {
  imports = [inputs.impermanence.nixosModules.impermanence];

  environment.persistence."/persist" = {
    hideMounts = false;
    files = ["/etc/machine-id"];
    directories =
      [
        "/etc/NetworkManager/system-connections"
        "/opt"
        "/root"
        "/usr/local"
      ]
      ++ lib.optionals (isWorkstation config.networking.hostName) [
        "/var/spool/atjobs"
        "/var/spool/atspool"
        "/var/spool/leafnode"
        "/var/spool/mail"
      ]
      ++ lib.optionals
      (config.networking.hostName == "SENTINEL-NIX" || config.networking.hostName == "BFG9k-NIX")
      [
        "/var/lib/AccountsService"
        "/var/lib/NetworkManager"
        "/var/lib/alsa"
        "/var/lib/bluetooth"
        "/var/lib/cni"
        "/var/lib/containers"
        "/var/lib/davmail"
        "/var/lib/docker"
        "/var/lib/flatpak"
        "/var/lib/geoclue"
        "/var/lib/libvirt"
        "/var/lib/lxc"
        "/var/lib/lxd"
        "/var/lib/machines"
        "/var/lib/nixos"
        "/var/lib/os-prober"
        "/var/lib/postfix"
        "/var/lib/power-profiles-daemon"
        "/var/lib/private"
        "/var/lib/regreet"
        "/var/lib/sbctl"
        "/var/lib/systemd"
        "/var/lib/upower"
        "/var/lib/wayland"
        "/var/lib/zerotier-one"
      ]
      ++ lib.optional (config.networking.hostName == "delta-zero") "/var/lib/davmail";
  };
  security.sudo.extraConfig = ''
    Defaults lecture = never
  '';
}
