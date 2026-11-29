# SPDX-FileCopyrightText: 2023-2026 Dom 'shymega' Rodriguez <shymega@shymega.org.uk>
#
# SPDX-License-Identifier: GPL-3.0-only
{
  lib,
  inputs,
  hostPlatform,
  username,
  ...
}: {
  imports = with inputs;
    [
      shypkgs-public.hmModules.${hostPlatform}.dwl
      nix-flatpak.homeManagerModules.nix-flatpak
      shyemacs-cfg.homeModules.emacs
    ]
    ++ [
      ../configs
      ../../modules/home/nixfigs-options.nix
      ../../modules/home/hypr/hypridle
      ../../modules/home/hypr/hyprland
      ../../modules/home/hypr/hyprlock
      ../../modules/home/hypr/hyprpaper
      ../../modules/home/kanshi
      ../../modules/home/swaync
      ../../modules/home/waybar
      ../../modules/home/win2k
      ../../modules/home/wpaperd
      ./git.nix
    ];

  nixfigs.kanshi.enable = true;

  home = {
    homeDirectory = lib.mkForce "${lib.getHomeDirectory username}";
    stateVersion = "26.05";
    inherit username;
  };

  services.emacs = {
    enable = true;
    client.enable = true;
    startWithUserSession = true;
    socketActivation.enable = true;
  };
}
