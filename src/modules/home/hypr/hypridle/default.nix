# SPDX-FileCopyrightText: 2023-2026 Dom 'shymega' Rodriguez <shymega@shymega.org.uk>
#
# SPDX-License-Identifier: GPL-3.0-only
{
  pkgs,
  config,
  lib,
  ...
}: let
  cfg = config.nixfigs.hypr.hypridle;

  lockScripts = import ../session-lock.nix {inherit pkgs lib;};
  lockPrep = lib.getExe lockScripts.lockPrep;
  unlockResume = lib.getExe lockScripts.unlockResume;
  wasScheduledWake = lib.getExe lockScripts.wasScheduledWake;
  lockAndWait = lib.getExe lockScripts.lockAndWait;
  lockCmd = lib.getExe lockScripts.hyprlockLaunch;

  mkDpms = x:
    assert lib.assertMsg (x == "on" || x == "off")
    "mkDpms: `x` must be \"on\" or \"off\", got \"${x}\""; "hl.dsp.dpms({ action = \"${x}\" })";
in {
  config = lib.mkIf cfg.enable {
    services.hypridle = {
      enable = true;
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
  };
}
