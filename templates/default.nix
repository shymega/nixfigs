# SPDX-FileCopyrightText: 2023-2026 Dom 'shymega' Rodriguez <shymega@shymega.org.uk>
#
# SPDX-License-Identifier: GPL-3.0-only
{inputs}: let
  theNixWay = inputs.the-nix-way.templates;
in
  theNixWay
  // {
    default = theNixWay.empty;
    empty = {
      path = ./empty;
      description = "An empty flake template that you can adapt to your own environment";
    };
  }
