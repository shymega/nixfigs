# SPDX-FileCopyrightText: 2023-2026 Dom 'shymega' Rodriguez <shymega@shymega.org.uk>
#
# SPDX-License-Identifier: GPL-3.0-only
{pkgs, ...}: {
  systemd = {
    services = {
      scheduled-suspend = {
        description = "Suspend the system on the nightly schedule";
        # Timer-triggered oneshot, not part of any boot target: without
        # this, nixos-rebuild switch re-runs it (suspending the machine
        # mid-switch) any time its unit definition changes.
        restartIfChanged = false;
        serviceConfig = {
          Type = "oneshot";
          ExecStart = "${pkgs.lib.getExe' pkgs.systemd "systemctl"} suspend";
        };
      };

      scheduled-wake = {
        description = "Resume the system on the morning schedule";
        # Timer-triggered oneshot, not part of any boot target: without
        # this, nixos-rebuild switch re-runs it (re-waking the system) any
        # time its unit definition changes.
        restartIfChanged = false;
        serviceConfig = {
          Type = "oneshot";
          ExecStart = "${pkgs.lib.getExe' pkgs.coreutils "true"}";
        };
      };
    };

    timers = {
      scheduled-suspend = {
        description = "Nightly suspend at 01:30";
        wantedBy = ["timers.target"];
        timerConfig = {
          OnCalendar = "*-*-* 01:30:00";
          AccuracySec = "1min";
          # Don't fire immediately on activation if the last scheduled time
          # was missed; only run on the next matching OnCalendar occurrence.
          Persistent = false;
          Unit = "scheduled-suspend.service";
        };
      };

      scheduled-wake = {
        description = "Morning resume at 07:30";
        wantedBy = ["timers.target"];
        timerConfig = {
          OnCalendar = "*-*-* 07:30:00";
          AccuracySec = "1min";
          # Arms an RTC alarm so the machine resumes from suspend to run this.
          WakeSystem = true;
          # Don't fire immediately on activation if the last scheduled time
          # was missed; only run on the next matching OnCalendar occurrence.
          Persistent = false;
          Unit = "scheduled-wake.service";
        };
      };
    };
  };
}
