# SPDX-FileCopyrightText: 2023-2026 Dom 'shymega' Rodriguez <shymega@shymega.org.uk>
#
# SPDX-License-Identifier: GPL-3.0-only
_: {
  programs.wezterm = {
    enable = true;
    settings = {
      set_environment_variables = {
        TERM = "xterm-256color";
      };
    };
  };
}
