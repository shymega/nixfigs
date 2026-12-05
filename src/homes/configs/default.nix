# SPDX-FileCopyrightText: 2023-2026 Dom 'shymega' Rodriguez <shymega@shymega.org.uk>
#
# SPDX-License-Identifier: GPL-3.0-only
{
  inputs,
  pkgs,
  config,
  username,
  hostPlatform,
  lib,
  libx,
  ...
}: let
  inherit (libx) isPC homePrefix isNixOS isLinux isDarwin;
  inherit (lib) getExe';
  homeDirectory = let
    getHomeDirectory = username: homePrefix + "/${username}";
  in
    getHomeDirectory username;
  rustCrates = with pkgs; [
    cargo-binutils
    cargo-bloat
    cargo-bootimage
    cargo-cross
    cargo-deny
    cargo-dist
    cargo-edit
    cargo-embassy
    cargo-espmonitor
    cargo-expand
    cargo-generate
    cargo-license
    cargo-make
    cargo-update
    cargo-watch
    cargo-workspaces
    cargo-xbuild
    difftastic
    espflash
    fclones
    fd
    just
    ldproxy
    ripgrep
    starship
    taskwarrior-tui
    tokei
    wasm-pack
    watchexec
    worker-build
    zoxide
  ];
in {
  imports = with inputs; [
    ./network-targets.nix
    ./programs/agent-sandbox.nix
    ./programs/alacritty.nix
    ./programs/antigravity-cli.nix
    ./programs/claude-code.nix
    ./programs/hyprland.nix
    ./programs/opencode.nix
    ./programs/pi-coding-agent.nix
    ./programs/sway.nix
    ./programs/wezterm.nix
    sops-nix.homeManagerModules.default
    nix-index-database.homeModules.nix-index
    _1password-shell-plugins.hmModules.default
    nixfigs-secrets.user
    shyemacs-cfg.homeModules.emacs
    stylix.homeModules.stylix
  ];

  home = {
    inherit username homeDirectory;
    enableNixpkgsReleaseCheck = true;
    stateVersion = "26.11";
    sessionVariables =
      {
        OLLAMA_HOST = "mjolnir-linux.laperm-anoles.ts.net:11434";
      }
      // config.systemd.user.sessionVariables;
    packages = with pkgs;
      [
        age
        alejandra
        alsa-utils
        android-tools
        b4
        bat
        bc
        brightnessctl
        cloudflared
        cocogitto
        curl
        dateutils
        dex
        difftastic
        distrobox
        dosbox
        elf2uf2-rs
        encfs
        exiftool
        eza
        firefox
        flatpak-xdg-utils
        fuse
        fzf
        gh
        glab
        gnumake
        go
        google-chrome
        gthumb
        halloy
        httpie
        hub
        hut
        imagemagick
        imapsync
        inetutils
        ispell
        jq
        leafnode
        libnotify
        lynx
        mkcert
        mpc
        mprisence
        mpv
        mupdf
        nb
        ncmpcpp
        neomutt
        networkmanagerapplet
        nh
        nix-prefetch
        nixfmt
        nixpkgs-review
        nodejs
        notmuch
        p7zip
        pass
        pdftk
        pi-coding-agent
        pizauth
        playerctl
        pre-commit
        prek
        public-inbox
        pwvucontrol
        python3Packages.pip
        python3Packages.virtualenv
        python3Packages.virtualenvwrapper
        q
        ranger
        rclone
        restic
        reuse
        rkvm
        rofi
        rot8
        ruff
        rustup
        sbcl
        scrcpy
        senpai
        sshfs
        statix
        step-cli
        swaks
        taskwarrior-tui
        tea
        timewarrior
        tmuxp
        toolbox
        totp
        twilight-kde
        units
        unrar
        unstable.beeper
        unstable.isync-patched
        unzip
        uv
        vdirsyncer
        w3m
        wayfarer
        waypipe
        wayvnc
        weechatWithChathistory
        wezterm
        wf-recorder
        wget
        whitesur-kde
        wl-mirror
        wlr-randr
        wm-menu
        zathura
        zellij
        zip
        (pkgs.doomEmacs {
          doomDir = "${inputs.self}/config/doom-emacs";
          doomLocalDir = "${homeDirectory}/.local/state/doom";
          emacs = pkgs.emacs-pgtk;
          experimentalFetchTree = true;
        })
        inputs.sops-nix.packages.${hostPlatform}.default
        inputs.snappy-switcher.packages.${hostPlatform}.default
      ]
      ++ (
        with pkgs;
          lib.optionals isPC (
            with pkgs; [
              android-studio
              android-studio-for-platform
              texlive.combined.scheme-full
              virt-manager
              virtiofsd
            ]
          )
      )
      ++ (with pkgs; [(git-wip.override {wipPrefix = "shymega";})])
      ++ rustCrates
      ++ (with pkgs; [
        clipman
        grim
        ollama
        slurp
        sway-contrib.grimshot
        swayidle
        swaylock
        waybar
        wdisplays
        wf-recorder
        wl-clipboard
      ]);
  };

  services = {
    swaync.enable = true;
    darkman = {
      enable = true;
      package = pkgs.darkman;
      settings = {
        usegeoclue = true;
      };
      darkModeScripts.gtk-theme = ''
        ${getExe' pkgs.dconf "dconf"} write /org/gnome/desktop/interface/gtk-theme "'Adwaita-dark'"
      '';

      lightModeScripts.gtk-theme = ''
        ${getExe' pkgs.dconf "dconf"} write /org/gnome/desktop/interface/gtk-theme "'Adwaita'"
      '';
    };
    keybase.enable = true;
    gpg-agent = {
      enable = true;
      pinentry.package = lib.mkForce pkgs.pinentry-gtk2;
      enableScDaemon = true;
      enableSshSupport = false;
      enableExtraSocket = true;
      grabKeyboardAndMouse = true;
      defaultCacheTtl = 34560000;
      maxCacheTtl = 34560000;
      extraConfig = ''
        auto-expand-secmem
        allow-preset-passphrase
        allow-emacs-pinentry
        allow-loopback-pinentry
      '';
    };
    gnome-keyring = {
      enable = true;
      components = ["secrets"];
    };
    mpd-discord-rpc.enable = false;
    mpris-proxy.enable = true;
    mpdris2.enable = true;
    emacs = {
      enable = true;
      client.enable = true;
      startWithUserSession = true;
      socketActivation.enable = true;
    };
    mpd = {
      enable = true;
      musicDirectory = "${config.home.homeDirectory}/Multimedia/Music/";
      extraConfig = ''
        audio_output {
            type "pipewire"
            name "PipeWire Output"
        }
      '';
    };
  };

  xdg.systemDirs.data = [
    "/usr/share"
    "/var/lib/flatpak/exports/share"
    "$HOME/.local/share/flatpak/exports/share"
  ];

  programs = {
    tmux = {
      enable = true;
      shortcut = lib.mkDefault "b";
      aggressiveResize = (isNixOS || isLinux) && !isDarwin;
      baseIndex = 0;
      keyMode = "emacs";
      newSession = false;
      terminal = "tmux-256color";
      escapeTime = 0;
      secureSocket = false; # FIXME: Force tmux to use /tmp for sockets (WSL2 compat)
      mouse = true;
      focusEvents = true;

      extraConfig = ''
        # https://old.reddit.com/r/tmux/comments/mesrci/tmux_2_doesnt_seem_to_use_256_colors/
        set -g default-terminal "tmux-256color"
        set -ga terminal-overrides ",*256col*:Tc"
        set -ga terminal-overrides '*:Ss=\E[%p1%d q:Se=\E[ q'
        set-environment -g COLORTERM "truecolor"

        # easy-to-remember split pane commands
        bind | split-window -h -c "#{pane_current_path}"
        bind - split-window -v -c "#{pane_current_path}"
        bind c new-window -c "#{pane_current_path}"

        bind-key -n Home send Escape "OH"
        bind-key -n End send Escape "OF"
        set -g window-status-format "[#I:#W(#(ps -o tpgid:1= -p #{pane_pid}),#{pane_current_path})#F]"
        set -g window-status-current-format "[#I:#W(#(ps -o tpgid:1= -p #{pane_pid}),#{pane_current_path})#F]"

        # Pass OSC 8 hyperlinks through to the outer terminal so URLs stay
        # clickable (hold Shift in Alacritty to bypass tmux's mouse grab).
        set -as terminal-features ",*:hyperlinks"
      '';

      clock24 = true;
      historyLimit = 10000;
    };
    _1password-shell-plugins = {
      enable = true;
      plugins = with pkgs; [
        awscli2
        cachix
        flyctl
        hcloud
        wrangler
      ];
    };
    zsh.enable = false;
    bash.enable = true;
    obs-studio = {
      enable = true;
      plugins = with pkgs.obs-studio-plugins; [
        wlrobs
        obs-backgroundremoval
        obs-pipewire-audio-capture
      ];
    };
    yt-dlp.enable = true;
    htop.enable = true;
    fish = {
      enable = true;
      interactiveShellInit = ''
        set fish_greeting # Disable greeting
      '';
      plugins = [
        # Enable a plugin (here grc for colorized command output) from nixpkgs
        {
          name = "grc";
          inherit (pkgs.fishPlugins.grc) src;
        }
        {
          name = "done";
          inherit (pkgs.fishPlugins.done) src;
        }
        {
          name = "sponge";
          inherit (pkgs.fishPlugins.sponge) src;
        }
      ];
    };
    atuin = {
      enable = true;
      package = pkgs.atuin;
      daemon.enable = true;
      enableBashIntegration = true;
      enableFishIntegration = true;
      settings = {
        ai.enabled = true;
        auto_sync = true;
        dialect = "uk";
        enter_accept = false;
        inline_height = 0;
        key_path = config.sops.secrets.atuin_key.path;
        session_path = config.sops.secrets.atuin_session.path;
        secrets_filter = true;
        search_mode = "fuzzy";
        show_preview = true;
        style = "auto";
        sync_address = "https://api.atuin.sh";
        sync_frequency = 0;
        update_check = false;
        workspaces = true;
        threads.capture = true;
        sync = {
          records = true;
        };
        daemon = {
          enabled = true;
          autostart = true;
          inherit (config.programs.atuin.settings) sync_frequency;
        };
        pty_proxy.enabled = true;
      };
    };
    nix-index-database.comma.enable = true;
    rbw.enable = true;
    neovim = {
      enable = true;
      viAlias = true;
      sideloadInitLua = true;
    };
    git = {
      enable = true;
      lfs.enable = true;
      settings.alias = {
        aa = "add --all";
        amend = "commit --amend";
        br = "branch";
        checkpoint = "stash --include-untracked; stash apply";
        cp = "checkpoint";
        cm = "commit -m";
        co = "checkout";
        dc = "diff --cached";
        dft = "difftool";
        hist = "log --pretty=format:\"%h %ad | %s%d [%an]\" --graph --date=short";
        lg = "log --graph --branches --oneline --decorate --pretty=format:'%C(yellow)%h%Creset -%C(auto)%d%Creset %s %Cgreen(%cr) %C";
        loc = "!git diff --stat `git hash-object -t tree /dev/null` | tail -1 | cut -d' ' -f5";
        st = "status -sb";
        sum = "log --oneline --no-merges";
        unstage = "reset --soft HEAD";
        revert = "revert --no-edit";
        squash-all = "!f(){ git reset $(git commit-tree HEAD^{tree} -m 'A new start');};f";
      };
      includes = with inputs; [{path = "${gitalias}/gitalias.txt";}];
    };
    vscode = {
      enable = true;
      package = pkgs.unstable.vscode.fhs;
    };
    direnv = {
      enable = true;
      nix-direnv.enable = true;
    };
    home-manager.enable = true;
    taskwarrior = {
      enable = true;
      package = pkgs.taskwarrior2;
      config = {
        report = {
          minimal.filter = "status:pending";
          active.columns = [
            "id"
            "start"
            "entry.age"
            "priority"
            "project"
            "due"
            "description"
          ];
          active.labels = [
            "ID"
            "Started"
            "Age"
            "Priority"
            "Project"
            "Due"
            "Description"
          ];
        };
      };
    };
  };
  news.display = "silent";

  systemd.user = let
    taskwCommonConfig = {
      ConditionPathExists = "${config.xdg.configHome}/task/taskrc";
      ConditionPathIsDirectory = "${config.xdg.dataHome}/task";
    };

    # Apps that live outside the Nix store (Flatpaks, plus 1Password/Beeper
    # as installed on the host): resolved through a login shell so they're
    # found via the host $PATH rather than a Nix store path. Watched over
    # by systemd --user and started as a dependency of the graphical
    # session, so this works the same under Sway, Hyprland and KDE Plasma.
    mkSessionApp = {
      description,
      command,
      extraAfter ? [],
    }: {
      Unit = {
        Description = description;
        PartOf = ["graphical-session.target"];
        # PartOf alone gives no start-ordering guarantee, so without this
        # these can race Hyprland's env-import/hyprland-session.target
        # exec-once and fail to launch until the compositor is restarted.
        After = ["graphical-session.target"] ++ extraAfter;
      };
      Service = {
        ExecStart = ''${lib.getExe pkgs.bash} -lc "${command}"'';
        Restart = "on-failure";
        RestartSec = 5;
      };
      Install.WantedBy = ["graphical-session.target"];
    };

    # Electron apps grab the Wayland GlobalShortcutsPortal for global
    # keyboard shortcuts by default; disable it so they don't grab the
    # keyboard.
    noGrab = "--disable-features=GlobalShortcutsPortal";
  in {
    timers = {
      task-sync = {
        Unit =
          taskwCommonConfig
          // {
            Description = "Taskwarrior auto sync timer";
          };
        Timer.OnCalendar = "*:0/30";
        Install.WantedBy = ["timers.target"];
      };
    };
    sessionVariables = {
      CLUTTER_BACKEND = "wayland";
      GDK_BACKEND = "wayland,x11";
      QT_QPA_PLATFORM = "wayland;xcb";
      MOZ_ENABLE_WAYLAND = "1";
      _JAVA_AWT_WM_NONREPARENTING = "1";
    };
    tmpfiles.rules = ["L %t/discord-ipc-0 - - - - app/com.discordapp.Discord/discord-ipc-0"];
    services = {
      task-sync = {
        Unit =
          taskwCommonConfig
          // {
            Description = "Taskwarrior auto sync service";
          };
        Service = {
          Type = "oneshot";
          ExecStartPre = "${getExe' pkgs.taskwarrior2 "task"}";
          ExecStart = "${getExe' pkgs.taskwarrior2 "task"} sync";
          ExecStartPost = "${getExe' pkgs.taskwarrior2 "task"} sync";
        };
      };

      # These start iconified into the tray, so they need the tray (waybar)
      # to already exist or they silently fall back to a normal window.
      discord = mkSessionApp {
        description = "Discord (Flatpak)";
        command = "flatpak run com.discordapp.Discord -- --start-minimized ${noGrab}";
        extraAfter = ["waybar.service"];
      };
      telegram = mkSessionApp {
        description = "Telegram Desktop (Flatpak)";
        command = "flatpak run org.telegram.desktop -- -startintray";
        extraAfter = ["waybar.service"];
      };
      element = mkSessionApp {
        description = "Element (Flatpak)";
        command = "flatpak run im.riot.Riot -- --hidden ${noGrab}";
        extraAfter = ["waybar.service"];
      };
      onepassword = mkSessionApp {
        description = "1Password";
        command = "1password --silent ${noGrab}";
      };
      beeper = mkSessionApp {
        description = "Beeper Desktop";
        # No CLI flag to start minimized to tray; enable "Keep Beeper
        # minimized on launch" in its own settings instead.
        command = "beeper ${noGrab}";
        extraAfter = ["waybar.service"];
      };
    };
  };
  services.kdeconnect = {
    enable = true;
    indicator = true;
  };
  stylix = {
    enable = true;
    autoEnable = false;
    enableReleaseChecks = true;
    base16Scheme = "${pkgs.base16-schemes}/share/themes/zenburn.yaml";
    image = "${inputs.nixfigs-wallpapers}/wallpapers/001.jpg";
    fonts.monospace = {
      package = pkgs.nerd-fonts.blex-mono;
      name = "IBM Plex Mono Light";
    };
    fonts.sizes.terminal = 11.5;
    targets = {
      alacritty.enable = true;
      gnome.enable = true;
      kde.enable = false;
      hyprland = {
        enable = true;
        hyprpaper.enable = false;
      };
      hyprlock.enable = false;
      rofi.enable = true;
      sway.enable = true;
      swaylock.enable = true;
      tmux.enable = true;
      waybar.enable = true;
      wezterm.enable = true;
    };
  };
}
