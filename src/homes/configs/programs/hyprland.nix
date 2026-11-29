# SPDX-FileCopyrightText: 2023-2026 Dom 'shymega' Rodriguez <shymega@shymega.org.uk>
#
# SPDX-License-Identifier: GPL-3.0-only
{
  pkgs,
  config,
  lib,
  inputs,
  ...
} @ args: let
  hasosConfig = builtins.hasAttr "osConfig" args;
  hostIs = name: hasosConfig && args.osConfig.networking.hostName == name;

  isMjolnir = hostIs "MJOLNIR-LINUX";
  isFreyr = hostIs "FREYR-LINUX";
  isHeimdall = hostIs "HEIMDALL-LINUX";
  isWork = hostIs "ct-lt-2506-nixos";
  needsNoAtomicDrm = args.osConfig.nixfigs.graphical.needsNoAtomicDrm or false;

  lockScripts = import ./session-lock.nix {inherit pkgs lib;};
  lockPrep = lib.getExe lockScripts.lockPrep;
  unlockResume = lib.getExe lockScripts.unlockResume;
  wasScheduledWake = lib.getExe lockScripts.wasScheduledWake;
  lockAndWait = lib.getExe lockScripts.lockAndWait;

  mkDpms = x:
    assert lib.assertMsg (x == "on" || x == "off")
    "mkDpms: `x` must be \"on\" or \"off\", got \"${x}\""; "hl.dsp.dpms({ action = \"${x}\" })";

  # Shared by `lock_cmd` and `after_sleep_cmd` below: both just need "make
  # sure hyprlock is running, launch it in its own scope if not" (see
  # `hyprlockLaunch` in session-lock.nix for why "its own scope" matters).
  lockCmd = lib.getExe lockScripts.hyprlockLaunch;
in {
  imports = with inputs; [
    hyprland.homeManagerModules.default
  ];

  wayland.windowManager.hyprland = let
    snappy-switcher = let
      inherit (inputs.snappy-switcher.packages.${pkgs.stdenv.hostPlatform.system}) default;
    in
      lib.getExe default;

    hyprshot = lib.getExe pkgs.hyprshot;
    brightnessctl = lib.getExe pkgs.brightnessctl;
    swaync-client = "${pkgs.swaynotificationcenter}/bin/swaync-client";

    lua = lib.generators.mkLuaInline;
    dsp = {
      exec = cmd: lua ''hl.dsp.exec_cmd("${cmd}")'';
      close = lua "hl.dsp.window.close()";
      exit = lua "hl.dsp.exit()";
      float = lua ''hl.dsp.window.float({ action = "toggle" })'';
      fullscreen = lua "hl.dsp.window.fullscreen()";
      pseudo = lua "hl.dsp.window.pseudo()";
      layout = msg: lua ''hl.dsp.layout("${msg}")'';
      focus = dir: lua ''hl.dsp.focus({ direction = "${dir}" })'';
      swap = dir: lua ''hl.dsp.window.swap({ direction = "${dir}" })'';
      toggleSpecial = name: lua ''hl.dsp.workspace.toggle_special("${name}")'';
      moveToSpecial = name: lua ''hl.dsp.window.move({ workspace = "special:${name}" })'';
      focusWorkspace = ws: lua ''hl.dsp.focus({ workspace = "${toString ws}" })'';
      moveToWorkspace = ws: lua ''hl.dsp.window.move({ workspace = "${toString ws}" })'';
      moveToDirection = dir: lua ''hl.dsp.window.move({ direction = "${dir}" })'';
      drag = lua "hl.dsp.window.drag()";
      resize = lua "hl.dsp.window.resize()";
      sendshortcut = mod: key: lua ''hl.dsp.send_shortcut({ mods = "${mod}", key = "${key}" })'';
      env = k: v: lua ''hl.env("${k}", "${v}")'';
    };

    # Toggle between the `split-monitor-workspaces` plugin (per-monitor
    # workspaces) and Hyprland's stock, shared-workspace management.
    useSplitMonitorWorkspaces = true;

    # The `split-monitor-workspaces` Lua library exposes `smw.workspace` /
    # `smw.move_to_workspace` as closures compatible with `hl.bind`, so call
    # into it directly instead of shelling out to `hyprctl dispatch`.
    splitWorkspace = ws: lua ''smw.workspace("${toString ws}")'';
    splitMoveToWorkspace = ws: lua ''smw.move_to_workspace("${toString ws}")'';

    bindOpts = keys: dispatcher: opts: {
      _args = [
        keys
        dispatcher
        opts
      ];
    };

    layoutBinds = [
      (bindOpts "SUPER + J" (dsp.layout "swapwithmaster") {description = "master: swap the focused window with the master";})
      (bindOpts "SUPER + M" (dsp.layout "focusmaster") {description = "master: focus the master window";})
      (bindOpts "SUPER + I" (dsp.layout "addmaster") {description = "master: add the focused window to the master area";})
      (bindOpts "SUPER + D" (dsp.layout "removemaster") {description = "master: remove the focused window from the master area";})
      (bindOpts "SUPER + O" (dsp.layout "orientationnext") {description = "master: cycle the master area orientation";})
    ];

    toWorkspaceKey = n:
      if n == 10
      then "0"
      else toString n;

    workspaceBinds = lib.concatMap (
      i: let
        key = toWorkspaceKey i;
      in
        if useSplitMonitorWorkspaces
        then [
          (bindOpts "SUPER + ${key}" (splitWorkspace i) {description = "Focus workspace ${toString i} on the active monitor";})
          (bindOpts "SUPER + SHIFT + ${key}" (splitMoveToWorkspace i) {description = "Move the focused window to workspace ${toString i} on the active monitor";})
        ]
        else [
          (bindOpts "SUPER + ${key}" (dsp.focusWorkspace i) {description = "Focus workspace ${toString i}";})
          (bindOpts "SUPER + SHIFT + ${key}" (dsp.moveToWorkspace i) {description = "Move the focused window to workspace ${toString i}";})
        ]
    ) (lib.range 1 10);
  in {
    enable = true;
    package = null;
    portalPackage = null;
    systemd.enable = true;
    xwayland.enable = true;
    configType = "lua";
    extraConfig = lib.optionalString useSplitMonitorWorkspaces ''
      smw.setup({
        workspace_count = 10,
        keep_focused = true,
        enable_notifications = false,
        -- Don't pre-create empty workspaces: keeps the waybar workspaces
        -- module showing only workspaces that actually have windows (plus
        -- the currently focused one).
        enable_persistent_workspaces = false,
        enable_wrapping = true,
      })

      -- On `monitor.removed`, split-monitor-workspaces only unmaps the
      -- departed monitor's own workspace range; it doesn't recompute a
      -- contiguous mapping across the monitors that remain (that only
      -- happens on `config.reloaded`, via monitors.remap_all_monitors()).
      -- Left alone, the surviving monitor(s) would keep showing gappy,
      -- out-of-order workspace numbers instead of a clean 1..N layout.
      --
      -- Force a config reload here so smw's own `config.reloaded` handler
      -- runs and remaps everything, instead of reaching into its internal
      -- (non-public) API ourselves.
      hl.on("monitor.removed", function()
        hl.exec_cmd("hyprctl reload")
      end)
    '';
    settings = {
      smw = lib.optionalAttrs useSplitMonitorWorkspaces {
        _var = lua ''
          (function()
            package.path = package.path .. ";${inputs.split-monitor-workspaces}/lua/?.lua"
            return require("split-monitor-workspaces")
          end)()'';
      };
      bind = let
        lock_cmd = lib.getExe (pkgs.writeShellScriptBin "lock-cmd" ''
          #!/usr/bin/env bash
          loginctl lock-session
        '');
      in
        [
          (bindOpts "SUPER + RETURN" (dsp.exec "${lib.getExe pkgs.alacritty}") {description = "Open a terminal (Alacritty)";})
          (bindOpts "SUPER + P" (dsp.exec "${lib.getExe pkgs.wm-menu}") {description = "Open the application launcher";})
          (bindOpts "SUPER + L" (dsp.exec "${lock_cmd}") {description = "Lock the session";})

          # Window management
          (bindOpts "SUPER + Q" dsp.close {description = "Close the focused window";})
          (bindOpts "SUPER + SHIFT + Q" dsp.exit {description = "Exit Hyprland";})
          (bindOpts "SUPER + V" dsp.float {description = "Toggle floating for the focused window";})
          (bindOpts "SUPER + F" dsp.fullscreen {description = "Toggle fullscreen for the focused window";})

          # Focus
          (bindOpts "SUPER + down" (dsp.focus "down") {description = "Focus the window below";})
          (bindOpts "SUPER + left" (dsp.focus "left") {description = "Focus the window to the left";})
          (bindOpts "SUPER + right" (dsp.focus "right") {description = "Focus the window to the right";})
          (bindOpts "SUPER + up" (dsp.focus "up") {description = "Focus the window above";})

          # Swap windows
          (bindOpts "SUPER + CTRL + down" (dsp.swap "down") {description = "Swap the focused window with the one below";})
          (bindOpts "SUPER + CTRL + left" (dsp.swap "left") {description = "Swap the focused window with the one to the left";})
          (bindOpts "SUPER + CTRL + right" (dsp.swap "right") {description = "Swap the focused window with the one to the right";})
          (bindOpts "SUPER + CTRL + up" (dsp.swap "up") {description = "Swap the focused window with the one above";})

          # Move active window to another monitor in the given direction.
          # `silent` keeps focus on the source monitor.
          (bindOpts "SUPER + SHIFT + down" (dsp.moveToDirection "down") {description = "Move the focused window to the monitor below";})
          (bindOpts "SUPER + SHIFT + left" (dsp.moveToDirection "left") {description = "Move the focused window to the monitor on the left";})
          (bindOpts "SUPER + SHIFT + right" (dsp.moveToDirection "right") {description = "Move the focused window to the monitor on the right";})
          (bindOpts "SUPER + SHIFT + up" (dsp.moveToDirection "up") {description = "Move the focused window to the monitor above";})

          # Screenshots
          (bindOpts "Print" (dsp.exec "${hyprshot} -m region --clipboard-only") {description = "Screenshot a region to the clipboard";})
          (bindOpts "SHIFT + Print" (dsp.exec "${hyprshot} -m window --clipboard-only") {description = "Screenshot the focused window to the clipboard";})
          (bindOpts "CTRL + Print" (dsp.exec "${hyprshot} -m output --clipboard-only") {description = "Screenshot the focused output to the clipboard";})
          (bindOpts "SUPER + SHIFT + Print" (dsp.exec "${hyprshot} -m region") {description = "Screenshot a region to a file";})

          # Clipboard history / notifications
          (bindOpts "SUPER + C" (dsp.exec "alacritty --class clipse -e ${pkgs.clipse}/bin/clipse") {description = "Open clipboard history";})
          (bindOpts "SUPER + N" (dsp.exec "${swaync-client} -t -sw") {description = "Toggle the notification center";})
          (bindOpts "SUPER + SHIFT + N" (dsp.exec "${swaync-client} -d -sw") {description = "Toggle do-not-disturb";})

          (bindOpts "XF86AudioPlay" (dsp.exec "${pkgs.playerctl}/bin/playerctl -a play-pause") {description = "Play/pause media";})

          (bindOpts "ALT + TAB" (dsp.exec "${snappy-switcher} next") {description = "Switch to the next window";})

          (bindOpts "ALT + SHIFT + Tab" (dsp.exec "${snappy-switcher} prev") {description = "Switch to the previous window";})

          # Volume keys
          (bindOpts "XF86AudioRaiseVolume" (dsp.exec "wpctl set-volume @ 5%+") {
            locked = true;
            repeating = true;
            description = "Raise volume by 5%";
          })
          (bindOpts "XF86AudioLowerVolume" (dsp.exec "wpctl set-volume @ 5%-") {
            locked = true;
            repeating = true;
            description = "Lower volume by 5%";
          })
          (bindOpts "XF86AudioMute" (dsp.exec "wpctl set-mute @ toggle") {
            locked = true;
            description = "Toggle mute";
          })
          (bindOpts "XF86AudioMicMute" (dsp.exec "wpctl set-mute u/DEFAULT_AUDIO_SOURCE@ toggle") {
            locked = true;
            description = "Toggle microphone mute";
          })

          # Backlight keys
          (bindOpts "XF86MonBrightnessUp" (dsp.exec "${brightnessctl} -e4 -n2 set 5%+") {
            locked = true;
            repeating = true;
            description = "Raise screen brightness by 5%";
          })
          (bindOpts "XF86MonBrightnessDown" (dsp.exec "${brightnessctl} -e4 -n2 set 5%-") {
            locked = true;
            repeating = true;
            description = "Lower screen brightness by 5%";
          })

          # Mouse move/resize
          (bindOpts "SUPER + mouse:272" dsp.drag {
            mouse = true;
            description = "Drag-move the focused window with the mouse";
          })
          (bindOpts "SUPER + mouse:273" dsp.resize {
            mouse = true;
            description = "Resize the focused window with the mouse";
          })

          (bindOpts "switch:on:Lid Switch" (lua (mkDpms "off")) {
            locked = true;
            description = "Turn the screen off when the laptop lid closes";
          })
          (bindOpts "switch:off:Lid Switch" (lua (mkDpms "on")) {
            locked = true;
            description = "Turn the screen on when the laptop lid opens";
          })
        ]
        ++ layoutBinds
        ++ workspaceBinds;

      mod = {
        _var = "SUPER";
      };

      shiftMod = {
        _var = "SUPER + SHIFT";
      };

      monitor = [
        {
          output = "WAYLAND-1";
          disabled = true;
        }
      ];

      config = {
        binds.drag_threshold = 10;
        general = {
          gaps_in = 2;
          gaps_out = 2;
          border_size = 2;
          layout = "master";
        };
        decoration = {
          rounding = 7;
          rounding_power = 4;
          active_opacity = 1;
          blur = {
            enabled = true;
            size = 8;
            passes = 3;
            noise = 0.01;
            contrast = 0.9;
            brightness = 0.8;
            popups = true;
          };
          shadow.enabled = true;
        };
        input = {
          follow_mouse = 1;
          touchpad.natural_scroll = false;
          touchdevice.enabled = false;
          sensitivity = 0.5;
          kb_layout = "us";
        };
        ecosystem = {
          no_update_news = true;
          no_donation_nag = true;
        };
        animations.enabled = true;
        misc = {
          allow_session_lock_restore = true;
          anr_missed_pings = 10;
          disable_autoreload = false;
          disable_hyprland_guiutils_check = true;
          disable_hyprland_logo = true;
          disable_splash_rendering = true;
          focus_on_activate = false;
          key_press_enables_dpms = true;
          lockdead_screen_delay = 5000;
          mouse_move_enables_dpms = false;
          vrr = 0;
        };
        render.direct_scanout = false;
        cursor = {
          no_hardware_cursors = true;
        };
        debug = {
          disable_scale_checks = true;
        };
        xwayland = {
          force_zero_scaling = true;
          enabled = true;
          use_nearest_neighbor = false;
        };
      };

      layer_rule = [
        {
          name = "blur-notifications";
          ignore_alpha = 0;
          blur = true;
          match.namespace = "notifications";
        }
      ];

      env = let
        toEnv = e: let
          p = lib.splitString "," e;
        in {
          _args = [(lib.head p) (lib.concatStringsSep "," (lib.tail p))];
        };
      in
        map toEnv
        ([
            "GDK_BACKEND,wayland"
            "GDK_SCALE,${
              if (isFreyr || isHeimdall || isWork)
              then "1"
              else "2"
            }"
            "MOZ_ENABLE_WAYLAND,1"
            "QT_AUTO_SCREEN_SCALE_FACTOR,1"
            "QT_QPA_PLATFORM,wayland;xcb"
            "QT_ENABLE_HIGHDPI_SCALING,1"
            "QT_WAYLAND_DISABLE_WINDOWDECORATION,1"
            "SDL_VIDEODRIVER,wayland"
            "XDG_SESSION_TYPE,wayland"
            "XCURSOR_SIZE,24"
            "HYPRCURSOR_SIZE,24"
            "_JAVA_AWT_WM_NONREPARENTING,1"
          ]
          ++ lib.optionals (isMjolnir || isWork) [
            "GBM_BACKEND,nvidia-drm"
            "LIBVA_DRIVER_NAME,iHD"
            "NVD_BACKEND,direct"
            "PROTON_ENABLE_NGX_UPDATER,1"
            "__GLX_VENDOR_LIBRARY_NAME,nvidia"
            "__GL_MaxFramesAllowed,1"
            "__GL_VRR_ALLOWED,0"
            "__VK_LAYER_NV_optimus,NVIDIA_only"
          ]
          ++ lib.optionals needsNoAtomicDrm [
            "AQ_NO_ATOMIC,1"
          ]);

      window_rule = [
        {
          name = "fix-mpv-flickerng";
          match.class = "mpv";
          content = "none";
        }
        {
          name = "float-clipse";
          match.class = "clipse";
          float = true;
          size = "622 652";
        }
      ];

      on = {
        _args = let
          exec-once = pkgs.writeShellScriptBin "autostart" ''
            ${pkgs.bat}/bin/bat cache --build &
            ${pkgs.clipse}/bin/clipse -listen &
            ${pkgs.wl-clip-persist}/bin/wl-clip-persist --clipboard regular &
            ${pkgs.xrdb}/bin/xrdb -merge $HOME/.Xresources &
            ${pkgs.sunsetr}/bin/sunsetr &
            ${snappy-switcher} --daemon &
            ${pkgs.iio-hyprland}/bin/iio-hyprland &

            wait $(jobs -p)
          '';
        in [
          "hyprland.start"
          (lua ''
            function()
              hl.exec_cmd("${lib.getExe exec-once}")
            end'')
        ];
      };
    };
  };

  services.hypridle = {
    enable = config.wayland.windowManager.hyprland.enable;
    settings = {
      general = {
        # Let media players (Firefox, mpv, Steam) hold off the idle timers.
        ignore_dbus_inhibit = false;
        ignore_systemd_inhibit = false;
        lock_cmd = lockCmd;
        # `|| true` after swaync-client: swaync isn't guaranteed to be up
        # (or installed) on every session, and a failed DND toggle shouldn't
        # abort the rest of the lock/unlock chain.
        on_lock_cmd = "${lockPrep} && (swaync-client -dn || true) && hyprctl dispatch '${mkDpms "off"}'";
        on_unlock_cmd = "${unlockResume} && (swaync-client -df || true) && hyprctl dispatch '${mkDpms "on"}'";
        before_sleep_cmd = lockAndWait;
        # hypridle's idle listener timers aren't suspend-aware and don't
        # reset across a sleep cycle (see hyprwm/hypridle #73, #178), so a
        # listener that already fired pre-suspend (e.g. the 90s lock-screen
        # re-blank below) never re-arms after resume. Restarting the
        # service gives every listener a clean slate; backgrounding it
        # avoids killing the shell mid-restart since systemctl hands the
        # request straight to systemd.
        # Skip forcing the display back on when the machine was woken by an
        # unattended RTC timer (see `wasScheduledWake`) -- nobody is there to
        # look at it, so turning it on just leaves it lit until the next
        # idle cycle catches up.
        # `lockCmd` here is a self-heal, not a duplicate of `before_sleep_cmd`:
        # hyprlock aborts outright if a monitor gets torn down and recreated
        # while it's live-polling it (upstream hyprwm/hyprlock #991), which
        # outputs reliably do across a suspend/resume cycle (see "removed
        # iface" in hypridle's wayland log right at resume). Since
        # `before_sleep_cmd` always locks before every suspend, the session
        # is guaranteed locked by the time this runs, so a no-op `pidof`
        # check is enough to tell "hyprlock survived" from "it died
        # mid-suspend and needs relaunching" without leaving the bare
        # "oopsie daisy" lock screen up until the next idle cycle relocks.
        after_sleep_cmd = "${wasScheduledWake} || hyprctl dispatch '${mkDpms "on"}'; ${lockCmd}; (systemctl --user restart hypridle.service &disown)";
      };
      listener = [
        {
          timeout = 150;
          on-timeout = "brightnessctl -s set 10";
          on-resume = "brightnessctl -r";
        }
        {
          timeout = 290;
          on-timeout = "loginctl lock-session";
        }
        {
          timeout = 310;
          on-timeout = "hyprctl dispatch '${mkDpms "off"}'";
          on-resume = "hyprctl dispatch '${mkDpms "on"}' && brightnessctl -r";
        }
        {
          # Hyprland wakes the monitor on any input while hyprlock is up
          # (e.g. typing a password), even with DPMS off. This re-blanks
          # the screen after 90s of no further interaction with the lock
          # screen, independent of the pre-lock idle chain above.
          timeout = 90;
          on-timeout = "pidof hyprlock && hyprctl dispatch '${mkDpms "off"}'";
        }
      ];
    };
  };

  programs.hyprlock = {
    enable = config.services.hypridle.enable;
    settings = {
      general = {
        hide_cursor = true;
        ignore_empty_input = true;
      };

      # None of these hosts have a fingerprint reader, but hyprlock's
      # fingerprint auth backend is on by default and, once enabled, opens a
      # system D-Bus connection whose fd it polls in the main event loop
      # alongside the Wayland fd. That connection reliably gets a POLLHUP
      # right as the system actually suspends, and hyprlock treats *any*
      # POLLHUP on a polled fd as fatal (`RASSERT` at hyprlock.cpp:412),
      # aborting with SIGABRT instead of reconnecting. That's what was
      # crashing hyprlock around suspend/resume on HEIMDALL-LINUX
      # (confirmed via `coredumpctl info` -- abort landed squarely on the
      # dbus pollfd id right as `PrepareForSleep` fired). Disabling the
      # unused fingerprint backend keeps that dbus connection from ever
      # being opened.
      auth.fingerprint.enabled = false;

      animations = {
        enabled = true;
        fade_in = {
          duration = 300;
          bezier = "easeOutQuint";
        };
        fade_out = {
          duration = 300;
          bezier = "easeOutQuint";
        };
      };
      background = [
        {
          path = "screenshot";
          blur_passes = 3;
          blur_size = 8;
        }
      ];

      label = [
        {
          monitor = "";
          text = "$TIME";
          font_size = 64;
          font_family = "sans-serif";
          color = "rgb(202, 211, 245)";
          position = "0, 160";
          halign = "center";
          valign = "center";
          shadow_passes = 2;
        }
        {
          monitor = "";
          text = "cmd[update:3600000] date +'%A, %d %B'";
          font_size = 20;
          font_family = "sans-serif";
          color = "rgb(202, 211, 245)";
          position = "0, 90";
          halign = "center";
          valign = "center";
          shadow_passes = 2;
        }
      ];

      input-field = [
        {
          size = "200, 50";
          position = "0, -80";
          monitor = "";
          dots_center = true;
          fade_on_empty = false;
          font_color = "rgb(202, 211, 245)";
          inner_color = "rgb(91, 96, 120)";
          outer_color = "rgb(24, 25, 38)";
          outline_thickness = 5;
          placeholder_text = "<span foreground=\"##cad3f5\">Password...</span>";
          shadow_passes = 2;
        }
      ];
    };
  };

  home.packages = lib.optionals config.wayland.windowManager.hyprland.enable [
    (pkgs.writeShellScriptBin "recover-hyprland" ''
      set -euo pipefail
      exec ${lib.getExe config.programs.hyprlock.package}
    '')
  ];
  services.swaync.enable = true;

  services.wpaperd = {
    enable = true;
    settings = {
      default = {
        duration = "15m";
        sorting = "random";
      };
      any = {
        path = "${inputs.nixfigs-wallpapers}/wallpapers/";
      };
    };
  };

  services.hyprpaper = {
    enable = !config.services.wpaperd.enable;
    package = pkgs.hyprpaper;
    settings = {
      splash = false;
      wallpaper = [
        {
          monitor = "";
          path = "${inputs.nixfigs-wallpapers}/wallpapers/";
        }
      ];
    };
  };

  programs.hyprshot.enable = config.wayland.windowManager.hyprland.enable;
  services.hyprpolkitagent.enable = true;

  programs.waybar = {
    enable = true;
    systemd.enable = config.programs.waybar.enable;
    style = import ./waybar-style.nix;
    settings.main = builtins.fromJSON (builtins.readFile ./waybar-config.json);
  };

  services.avizo.enable = true;
}
