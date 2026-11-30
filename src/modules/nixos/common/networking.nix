# SPDX-FileCopyrightText: 2023-2026 Dom 'shymega' Rodriguez <shymega@shymega.org.uk>
#
# SPDX-License-Identifier: GPL-3.0-only
#
{
  lib,
  libx,
  self,
  config,
  pkgs,
  inputs,
  ...
}: let
  inherit (libx) isNixOS;
  inherit (pkgs.lib) hasSuffix;
  isWork = lib.checkRoles ["work"] config;
  hasNetworkSecrets = config.sops.secrets ? network_manager_env;
  profiles =
    if hasNetworkSecrets
    then
      inputs.nixfigs-networks.networks.all
      // (
        if isWork
        then inputs.nixfigs-networks.networks.work
        else {}
      )
    else {};
  environmentFiles =
    lib.optionals hasNetworkSecrets [config.sops.secrets.network_manager_env.path]
    ++ lib.optionals isWork [config.sops.secrets.network_manager_work_env.path];
in {
  networking.networkmanager = {
    dns = "systemd-resolved";
    unmanaged = [
      "iphone0"
      "android0"
    ];
    ensureProfiles = {
      inherit profiles environmentFiles;
    };
    wifi.macAddress = "stable-ssid";
    wifi.scanRandMacAddress = true;
    ethernet.macAddress = "stable";
    wifi.powersave = true;
    enable = true;
    dispatcherScripts = lib.optionals (isNixOS && hasSuffix "-LINUX" config.networking.hostName) [
      {
        source = "${self}/static/nixos/rootfs/etc/NetworkManager/dispatcher.d/05-wireless-toggle";
        type = "basic";
      }
      {
        source = "${self}/static/nixos/rootfs/etc/NetworkManager/dispatcher.d/10-net-targets";
        type = "basic";
      }
    ];
  };

  networking.extraHosts = ''
    192.168.8.1 gl-inet.routers.rnet.rodriguez.org.uk
    100.70.185.78 mail.delta-zero.rodriguez.org.uk taskd.shymega.org.uk
  '';

  programs.nm-applet = {
    enable = true;
    indicator = true;
  };
}
