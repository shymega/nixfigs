# SPDX-FileCopyrightText: 2023-2026 Dom 'shymega' Rodriguez <shymega@shymega.org.uk>
#
# SPDX-License-Identifier: GPL-3.0-only
{
  config,
  lib,
  pkgs,
  ...
}:
with lib; let
  cfg = config.nixfigs.resticBackupWork;
in {
  options.nixfigs.resticBackupWork = {
    enable = mkEnableOption "scheduled restic backups over SSH/SFTP to a work backup host";

    sshUser = mkOption {
      type = types.str;
      description = "Remote SSH user on the backup host (provide via work host config/secrets).";
    };

    sshHost = mkOption {
      type = types.str;
      description = "Backup host (provide via work host config/secrets).";
    };

    sshIdentityFile = mkOption {
      type = types.path;
      description = "SSH private key used to authenticate to sshHost.";
    };

    remotePath = mkOption {
      type = types.str;
      default = "/home/${cfg.sshUser}/backups/${config.networking.hostName}";
      defaultText = literalExpression "/home/\${cfg.sshUser}/backups/\${config.networking.hostName}";
      description = "Path on sshHost used as this host's restic repository.";
    };

    paths = mkOption {
      type = types.listOf types.str;
      description = "Filesystem paths to back up.";
    };

    excludeFile = mkOption {
      type = types.path;
      description = "Plain-text file of restic exclude patterns (one per line).";
    };

    environmentFile = mkOption {
      type = types.path;
      description = "EnvironmentFile providing RESTIC_PASSWORD (secret-backed).";
    };

    onCalendar = mkOption {
      type = types.str;
      default = "*-*-* 0/2:00:00";
      description = "systemd.time(7) calendar spec. Defaults to every 2 hours.";
    };

    randomizedDelaySec = mkOption {
      type = types.str;
      default = "15m";
      description = "Random jitter added before each run.";
    };

    pruneOpts = mkOption {
      type = types.listOf types.str;
      default = [
        "--keep-hourly 24"
        "--keep-daily 7"
        "--keep-weekly 4"
        "--keep-monthly 6"
      ];
      description = "restic forget --prune retention policy, run after each backup.";
    };
  };

  config = mkIf cfg.enable {
    services.restic.backups.ssh = {
      repository = "sftp:${cfg.sshUser}@${cfg.sshHost}:${cfg.remotePath}";
      inherit (cfg) paths environmentFile;
      initialize = true;
      inhibitsSleep = true;
      extraOptions = [
        ''sftp.command="${lib.getExe' pkgs.openssh "ssh"} -i ${cfg.sshIdentityFile} -o BatchMode=yes -o StrictHostKeyChecking=accept-new ${cfg.sshUser}@${cfg.sshHost} -s sftp"''
      ];
      extraBackupArgs = [
        "--exclude-file=${cfg.excludeFile}"
        "--exclude-caches"
      ];
      timerConfig = {
        OnCalendar = cfg.onCalendar;
        RandomizedDelaySec = cfg.randomizedDelaySec;
        Persistent = false;
      };
      inherit (cfg) pruneOpts;
      runCheck = true;
      checkOpts = ["--read-data-subset=5%"];
    };

    environment.systemPackages = [
      (pkgs.writeShellScriptBin "restic-backup-now" ''
        set -euo pipefail
        echo "Triggering restic-backups-ssh.service (blocks until it finishes)..."
        ${lib.getExe' pkgs.systemd "systemctl"} start --wait restic-backups-ssh.service
        ${lib.getExe' pkgs.systemd "systemctl"} status --no-pager restic-backups-ssh.service
      '')
      (pkgs.writeShellScriptBin "restic-backup-status" ''
        set -euo pipefail
        echo "=== Last run ==="
        ${lib.getExe' pkgs.systemd "systemctl"} status --no-pager restic-backups-ssh.service || true
        echo
        echo "=== Next scheduled run ==="
        ${lib.getExe' pkgs.systemd "systemctl"} list-timers restic-backups-ssh.timer --no-pager
        echo
        echo "=== Recent log ==="
        ${lib.getExe' pkgs.systemd "journalctl"} -u restic-backups-ssh.service -n 50 --no-pager
        echo
        echo "=== Latest snapshots ==="
        restic-ssh snapshots --latest 5
      '')
    ];
  };
}
