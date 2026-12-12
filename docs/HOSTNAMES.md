<!--
SPDX-FileCopyrightText: 2023-2026 Dom 'shymega' Rodriguez <shymega@shymega.org.uk>

SPDX-License-Identifier: GPL-3.0-only
-->

# Hostnames

Hosts are moving from a Norse naming scheme to a modern DOOM one. Tracking
issue: #125.

## Convention

- **Workstations:** `NAME-<DISTRO>`. The suffix names the distro, not a
  generic `LINUX`: `NIX` (NixOS), `BZTE` (Bazzite), `CACHY` (CachyOS),
  `AROA` (Aurora), `WINDOWS` (Windows 11).
- **Servers:** a single `NAME` with no suffix.

## Planned renames

| Current          | New            | Hardware / role                   | Issue |
|------------------|----------------|-----------------------------------|-------|
| `FREYR-LINUX`    | `PRAETOR-NIX`  | GPD Win Max 2                     | #126  |
| `HEIMDALL-LINUX` | `SENTINEL-NIX` | GPD Duo                           | #127  |
| `MIMIR-LINUX`    | `VEGA-NIX`     | ThinkPad X220                     | #128  |
| `MJOLNIR-LINUX`  | `BFG9k-NIX`    | Intel + NVIDIA desktop            | #129  |
| `THIRA-LINUX`    | `UAC-NIX`      | Work ThinkPad                     | #130  |
| `rvmhyp-01`      | `FORTRESS`     | Dedicated server, VM hypervisor   | #131  |
| `rvmhyp-02`      | `MAYKR`        | Minisforum MS-S1 MAX, Ollama      | #132  |
| `TYR-LINUX`      | `BALLISTA-NIX` | ThinkPad X270                     | #133  |

`BFG9k-NIX` is mixed case, so exact `hostname` matches must use that
spelling.

`src/modules/nixos/common/networking.nix` only enables the NetworkManager
dispatcher scripts on hostnames ending in `-LINUX`. Update that check
during the rename, or the scripts will stop running.

## Retiring

- `TYR-LINUX` will be sold soon; it is renamed for now anyway.
- `MIMIR-LINUX` will be sold once `THIRA-LINUX` arrives.

## Keeping their names

- `SMITH-LINUX`
- `CLOCKWORK-DT-CM4`, `CLOCKWORK-UC-CM4`
- `GRDN-BED-UNIT`
- `DZR-BUSY-LIGHT`: Raspberry Pi Zero W by the office door, powered over
  microUSB. It shows the family when I'm busy.
