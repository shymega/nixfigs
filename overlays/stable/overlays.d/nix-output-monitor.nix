# SPDX-FileCopyrightText: 2023-2026 Dom 'shymega' Rodriguez <shymega@shymega.org.uk>
#
# SPDX-License-Identifier: GPL-3.0-only
final: prev: {
  nix-output-monitor = prev.nix-output-monitor.override {
    extraComposeFunctions = [
      (prev.haskell.lib.compose.appendPatch ./nix-output-monitor-pr321.patch)
    ];
  };

  nh = prev.nh.override {
    inherit (final) nix-output-monitor;
  };
}
