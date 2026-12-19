<!--
SPDX-FileCopyrightText: 2023-2026 Dom 'shymega' Rodriguez <shymega@shymega.org.uk>

SPDX-License-Identifier: GPL-3.0-only
-->

# Bootstrap images

Bootstrap images are initial-setup NixOS images for provisioning a new host.
They replace the old `installer-*` hosts.

## Hosts and outputs

| Host | Interface | Packages |
| --- | --- | --- |
| `bootstrap-x86_64-cli` | minimal CLI | `bootstrap-x86_64-cli-iso`, `bootstrap-x86_64-cli-netboot` |
| `bootstrap-x86_64-plasma` | KDE Plasma | `bootstrap-x86_64-plasma-iso`, `bootstrap-x86_64-plasma-netboot` |
| `bootstrap-aarch64-cli` | minimal CLI | `bootstrap-aarch64-cli-sd-image`, `bootstrap-aarch64-cli-netboot` |
| `bootstrap-aarch64-plasma` | KDE Plasma | `bootstrap-aarch64-plasma-sd-image`, `bootstrap-aarch64-plasma-netboot` |

Build an image with, for example:

```bash
nix build .#packages.x86_64-linux.bootstrap-x86_64-cli-iso
nix build .#packages.aarch64-linux.bootstrap-aarch64-cli-sd-image
```

The netboot packages contain `kernel`, `initrd` and `netboot.ipxe` for serving
over PXE/iPXE.

## Secrets

`secrets/personal/installer/config.yaml` is a placeholder-only template. Before
building for real use, replace the placeholders and encrypt it with `sops`:

- `headscale-auth-key`: Tailscale auth key for the Headscale control server.
- `installer-ssh-keys`: SSH public keys for the `installer` and `root` users.
- `network_manager_env`: environment file used by the flake-defined WiFi profiles.
- `zerotier-network-id`: unused by bootstrap hosts (kept for compatibility).

The Headscale join service skips `tailscale up` while the auth key still contains
a `REPLACE` placeholder, so an unconfigured image still boots.

Set the real control server URL in the host config via
`nixfigs.installer.headscale.controlUrl`; the default is a placeholder.

## Networking and ZFS

- NetworkManager loads the WiFi profiles from `inputs.nixfigs-networks.networks.all`
  when `network_manager_env` is available.
- x86_64 hosts use the CachyOS kernel and `zfs_cachyos`.
- aarch64 hosts use the LTS 6.18 kernel and the standard ZFS package.
