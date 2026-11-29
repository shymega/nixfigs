# SPDX-FileCopyrightText: 2023-2026 Dom 'shymega' Rodriguez <shymega@shymega.org.uk>
#
# SPDX-License-Identifier: GPL-3.0-only
{pkgs, ...}: {
  programs.gh = {
    enable = true;
    settings.git_protocol = "ssh";
  };

  programs.git = {
    enable = true;
    lfs.enable = true;
    userName = "Dom Rodriguez (Codethink)";
    userEmail = "Dom.Rodriguez@codethink.co.uk";
    ignore = [
      "result"
      "target"
      ".direnv"
      ".devenv.*"
      ".pre-commit-config.yaml"
      ".idea"
      ".vscode"
      "build"
      ".env"
      ".env*.local"
    ];
    extraConfig = {
      branch.autoSetupRebase = "always";
      checkout.defaultRemote = "origin";
      init.defaultBranch = "main";
      pull = {
        rebase = "merges";
        ff = "only";
      };
      rebase.autoSquash = true;
      format.signoff = true;
      push = {
        autoSetupRemote = true;
        default = "current";
        followTags = true;
      };
      color = {
        ui = "auto";
        branch = "auto";
        status = "auto";
      };
      commit = {
        gpgsign = true;
        template = "~/.gitmessage";
      };
      help.autocorrect = true;
      core.pager = pkgs.lib.getExe pkgs.bat;
      grep = {
        lineNumber = true;
        break = true;
        heading = true;
        extendedRegexp = true;
      };
      tag = {
        forceSignAnnotated = true;
        sort = "version:refname";
      };
      fetch = {
        prune = true;
        recurseSubmodules = "on-demand";
      };
      hub.protocol = "https";
      gpg.prompt = true;
      pack = {
        windowMemory = "2g";
        packSizeLimit = "1g";
      };
    };
  };
}
