# SPDX-FileCopyrightText: 2023-2026 Dom 'shymega' Rodriguez <shymega@shymega.org.uk>
#
# SPDX-License-Identifier: GPL-3.0-only
rec {
  roles = [
    "clockworkpi-dev"
    "clockworkpi-prod"
    "container"
    "darwin"
    "darwin-arm64"
    "darwin-x86"
    "embedded"
    "gaming"
    "github-runner"
    "gitlab-runner"
    "gpd-duo"
    "gpd-wm2"
    "minimal"
    "mobile-nixos"
    "nix-on-droid"
    "personal"
    "proxmox-lxc"
    "proxmox-vm"
    "raspberrypi-arm64"
    "raspberrypi-zero"
    "rnet"
    "shynet"
    "steam-deck"
    "work"
    "workstation"
    "wsl"
  ];
  utils = rec {
    inherit roles;

    normalizeRoles = configOrHostRoles:
      if builtins.isAttrs configOrHostRoles
      then configOrHostRoles.nixfigs.meta.rolesEnabled
      else configOrHostRoles;

    checkRole = role: builtins.elem role roles;
    checkRoleIn = targetRole: hostRoles:
      (checkRole targetRole) && (builtins.elem targetRole (normalizeRoles hostRoles));
    checkRoles = targetRoles: hostRoles: let
      targets =
        if builtins.isList targetRoles
        then targetRoles
        else [targetRoles];
      enabledRoles = normalizeRoles hostRoles;
    in
      (builtins.any checkRole targets)
      && (builtins.any (role: builtins.elem role enabledRoles) targets);
    checkAllRoles = targetRoles: hostRoles: let
      targets =
        if builtins.isList targetRoles
        then targetRoles
        else [targetRoles];
      enabledRoles = normalizeRoles hostRoles;
    in
      (builtins.all checkRole targets)
      && (builtins.all (role: builtins.elem role enabledRoles) targets);
    roleUtils = {
      inherit
        checkRole
        checkRoleIn
        checkRoles
        checkAllRoles
        ;
    };
  };
}
