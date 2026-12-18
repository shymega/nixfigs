# SPDX-FileCopyrightText: 2023-2026 Dom 'shymega' Rodriguez <shymega@shymega.org.uk>
#
# SPDX-License-Identifier: GPL-3.0-only
{
  inputs,
  config,
  pkgs,
  lib,
  ...
}: {
  imports = with inputs; [
    ./hardware-configuration.nix
    ./scheduled-sleep.nix
    ../../modules/nixos/brightness-reset.nix
    ../../modules/nixos/window-managers.nix
    nur-xddxdd.nixosModules.setupOverlay
    nur-xddxdd.nixosModules.nix-cache-attic
    nur-xddxdd.nixosModules.qemu-user-static-binfmt
    breezy-desktop.nixosModules.default
  ];

  services.breezy-desktop.enable = true;
  nixfigs.brightness-reset.enable = true;

  lantian.qemu-user-static-binfmt.enable = true;

  networking = {
    nftables.enable = true;
    hostName = "ct-lt-2506-nixos";
    hostId = "4304a8ce";
    usePredictableInterfaceNames = false;
  };
  zramSwap.enable = true;
  zramSwap.algorithm = "zstd";
  boot = {
    # USB display adapters, autoloaded by USB ID.
    extraModulePackages = lib.optionals (pkgs ? ms9133 && pkgs ? mct-t6) [
      (pkgs.ms9133.override {inherit (config.boot.kernelPackages) kernel kernelModuleMakeFlags;})
      (pkgs.mct-t6.override {inherit (config.boot.kernelPackages) kernel kernelModuleMakeFlags;})
    ];
    crashDump = {
      enable = true;
      reservedMemory = "256M";
    };

    loader = {
      limine = {
        enable = true;
        secureBoot.enable = true;
        maxGenerations = 3;
        additionalFiles = {
          "efi/shell/shell.efi" = "${pkgs.edk2-uefi-shell}/shell.efi";
          "efi/memtest86/memtest86.efi" = "${pkgs.memtest86-efi}/BOOTX64.efi";
        };
        extraEntries = ''
          /+Alt OSes
          // Universal Blue Aurora
          protocol: efi
          path: boot():/EFI/fedora/shimx64.efi

          /+Utilities
                 //UEFI Shell
                 protocol: efi
                 comment: Make sure secure boot is disabled before using any EFI utilites! -- Access the UEFI shell for troubleshooting and development
                 path: boot():/efi/shell/shell.efi
                 //Memtest86
                 protocol: efi
                 comment: Make sure secure boot is disabled before using any EFI utilites! -- Diagnose system memory issues and stress-test RAM modules
                 path: boot():/efi/memtest86/memtest86.efi
        '';
      };
      efi = {
        canTouchEfiVariables = true;
        efiSysMountPoint = "/boot/efi";
      };
      generationsDir.copyKernels = true;
      timeout = 6;
    };
    binfmt = {
      emulatedSystems = [
        "aarch64-linux"
        "armv6l-linux"
        "armv7l-linux"
        "riscv64-linux"
        "wasm32-wasip1"
        "wasm64-wasip1"
      ];
      registrations."riscv64-linux" = {
        wrapInterpreterInShell = false;
        preserveArgvZero = true;
        matchCredentials = true;
        fixBinary = true;
      };
    };

    supportedFilesystems = [
      "ntfs"
      "zfs"
    ];
    zfs.extraPools = ["tank"];
    zfs.devNodes = "/dev/disk/by-uuid";
    # `zfs_cachyos` only exists on the CachyOS kernel's `kernelPackages`;
    # the `lts` specialisations below force `kernelPackages` to
    # `linuxPackages_6_18`, which lacks it. `?` only checks for the
    # attribute's existence without forcing it, so this stays safe to
    # evaluate under any `kernelPackages`, falling back to `pkgs.zfs` there.
    zfs.package =
      config.boot.kernelPackages.zfs_cachyos or pkgs.zfs;

    initrd.supportedFilesystems = [
      "ntfs"
      "zfs"
    ];

    kernelParams = let
      # 32GB total RAM; ARC flexes between a 4GB floor and a 16GB cap (half of RAM).
      zfs_arc_min = 4 * 1024 * 1024 * 1024;
      zfs_arc_max = 16 * 1024 * 1024 * 1024;
    in [
      "nohibernate"
      "zfs.zfs_arc_max=${toString zfs_arc_max}"
      "zfs.zfs_arc_min=${toString zfs_arc_min}"

      # Reserve pstore/ramoops backing memory in a genuine e820 gap
      # (0x97000000-0x977fffff, 8MiB, unclaimed by System RAM or any
      # device) so a future oops/panic survives a reboot into
      # /sys/fs/pstore -> systemd-pstore.service. Re-verify this address
      # is still a free gap in `dmesg | grep BIOS-e820` if RAM/BIOS changes.
      "ramoops.mem_address=0x97000000"
      "ramoops.mem_size=0x400000"
      "ramoops.record_size=0x100000"
      "ramoops.console_size=0x100000"
      "ramoops.pmsg_size=0x100000"

      "pcie_aspm=off"
      "i915.enable_psr=0"

      # Keeps nvidia-drm attached to a framebuffer console across
      # suspend/resume. Without it, the PRIME-sync NVIDIA/Intel hybrid setup
      # only re-signals the hotplug/connector-status event for one output
      # on resume; others stay dark until a VT switch forces a full
      # connector re-probe.
      "nvidia_drm.fbdev=1"
    ];
    extraModprobeConfig = ''
      options kvm_intel nested=1
    '';

    kernelPackages = pkgs.cachyosKernels.linuxPackages-cachyos-latest;

    kernel.sysctl = {
      "fs.inotify.max_user_watches" = "819200";
      "kernel.printk" = "3 3 3 3";
    };

    initrd = {
      luks.devices = {
        crypt = {
          device = "/dev/disk/by-label/CRYPT";
          preLVM = true;
          crypttabExtraOpts = ["fido2-device=auto"];
        };
      };
      systemd = {
        services.rollback = {
          description = "Rollback ZFS datasets to a pristine state";
          wantedBy = ["initrd.target"];
          after = ["zfs-import-tank.service"];
          before = ["sysroot.mount"];
          path = [config.boot.zfs.package];
          serviceConfig.Type = "oneshot";
          script = ''
            zfs rollback -r tank/crypt/linuc/nixos/local/root@blank || true
          '';
        };
      };
    };
  };

  # Diagnostic for the Hyprland-only blank-screen/power-cycle crashes (not
  # seen on Sway or KDE on this same hardware): nothing was petting the
  # iTCO hardware watchdog (RuntimeWatchdogUSec was 0), so a true kernel
  # hang and an EC/firmware-initiated power cycle were indistinguishable --
  # both show up as a silent reset with an empty kernel ring buffer and
  # empty pstore. Petting it every 15s (half the iTCO's 30s timeout) means
  # a hang that reaches this far down will trip it instead. After the next
  # crash, check `wdctl /dev/watchdog0`'s BOOT-STATUS column: CARDRESET set
  # confirms a watchdog-triggered reset (kernel-level hang); still unset
  # means the power cycle originates below the OS (EC/firmware).
  systemd.settings.Manager.RuntimeWatchdogSec = "15s";

  systemd.shutdownRamfs = {
    storePaths = ["${config.boot.zfs.package}/bin/zfs"];
    contents."/etc/systemd/system-shutdown/zfs-rollback" = {
      source = pkgs.writeShellScript "zfs-rollback-shutdown" ''
        #!/bin/sh
        ${config.boot.zfs.package}/bin/zfs rollback -r tank/crypt/linuc/nixos/local/root@blank || true
      '';
    };
  };

  systemd.services.power-thermal-snapshot = {
    description = "Log sensor/power state for crash correlation";
    serviceConfig = {
      Type = "oneshot";
      ExecStart = "${pkgs.lm_sensors}/bin/sensors";
    };
  };
  systemd.timers.power-thermal-snapshot = {
    description = "Periodic power-thermal-snapshot logging";
    wantedBy = ["timers.target"];
    timerConfig = {
      OnBootSec = "30s";
      OnUnitActiveSec = "30s";
      AccuracySec = "5s";
    };
  };

  powerManagement = {
    enable = true;
  };

  hardware = {
    intelgpu.driver = lib.mkForce "i915";

    graphics = {
      enable = true;
      enable32Bit = true;
    };
    nvidia = {
      modesetting.enable = true;
      powerManagement.enable = false;
      powerManagement.finegrained = false;
      nvidiaPersistenced = false; # Allow D3cold for battery
      open = true;
      nvidiaSettings = true;
      package = config.boot.kernelPackages.nvidiaPackages.latest;
      prime = {
        sync.enable = true;
        offload = {
          enable = false;
          enableOffloadCmd = false;
        };
        intelBusId = lib.mkForce "PCI:0:2:0";
        nvidiaBusId = lib.mkForce "PCI:3:0:0";
      };
    };
  };

  services.thinkfan.sensors = [
    {
      type = "hwmon";
      query = "/sys/class/hwmon";
      name = "nvidia";
      optional = true;
    }
  ];

  services = {
    ollama = {
      enable = true;
      package = pkgs.ollama-cuda;
      models = "/var/lib/ollama/models";
      user = "ollamad-ai";
      loadModels = [
        "qwen2.5-coder:3b"
        "qwen3:4b"
        "deepseek-r1:1.5b"
      ];
    };
    power-profiles-daemon.enable = pkgs.lib.mkForce true;
    fwupd.enable = true;
    hardware.bolt.enable = true;
    zfs = {
      trim = {
        enable = true;
        interval = "Mon *-*-* 04:00:00";
      };
      autoScrub = {
        enable = true;
        interval = "Mon *-*-* 04:00:00";
      };
      autoSnapshot.enable = true;
    };
    xserver = {
      enable = true;
      videoDrivers = [
        "modesetting"
        "nvidia"
        "displaylink"
      ];
    };
    smartd = {
      enable = true;
      autodetect = true;
    };
    thermald.enable = true;
    udev = {
      extraRules = ''
        SUBSYSTEM=="power_supply", KERNEL=="AC", ATTR{online}=="0", RUN+="${pkgs.lib.getExe' pkgs.systemd "systemctl"} --no-block start battery.target"
        SUBSYSTEM=="power_supply", KERNEL=="AC", ATTR{online}=="1", RUN+="${pkgs.lib.getExe' pkgs.systemd "systemctl"} --no-block start ac.target"

        # WFH - Ploopy, Keychron Q11, Wireless Mouse receiver - turn off USB suspend
        ACTION=="add|change", SUBSYSTEM=="usb", ATTRS{idVendor}=="1bcf", ATTRS{idProduct}=="0005", ATTR{power/autosuspend}="-1"
        ACTION=="add|change", SUBSYSTEM=="usb", ATTRS{idVendor}=="3434", ATTRS{idProduct}=="01e0", ATTR{power/autosuspend}="-1"
        ACTION=="add|change", SUBSYSTEM=="usb", ATTRS{idVendor}=="25a7", ATTRS{idProduct}=="fa61", ATTR{power/autosuspend}="-1"

        # Office mouse/keyboard
        ACTION=="add|change", SUBSYSTEM=="usb", ATTRS{idVendor}=="045e", ATTRS{idProduct}=="00cb", ATTR{power/autosuspend}="-1"
        ACTION=="add|change", SUBSYSTEM=="usb", ATTRS{idVendor}=="046d", ATTRS{idProduct}=="c31c", ATTR{power/autosuspend}="-1"

        # Thinkpad dock (WFH)
        SUBSYSTEM=="usb", ACTION=="add|change", ATTR{idVendor}=="17ef", ATTR{idProduct}=="3066", SYMLINK+="docked", TAG+="systemd"

        # Thinkpad dock (office)
        SUBSYSTEM=="usb", ACTION=="add|change", ATTR{idVendor}=="17ef", ATTR{idProduct}=="30a9", SYMLINK+="docked", TAG+="systemd"

        # KVM - active input stub
        SUBSYSTEM=="usb", ACTION=="add|change|remove", ATTR{idVendor}=="13ba", ATTR{idProduct}=="0018",  SYMLINK+="currkvm", TAG+="systemd"
      '';
    };
    logind = {
      settings.Login = {
        HandleLidSwitchDocked = "ignore";
        HandleLidSwitchExternalPower = "ignore";
        LidSwitchDocked = "ignore";
        LidSwitchExternalPower = "ignore";
        LidSwitchIgnoreInhibited = "no";
      };
    };
  };

  programs.command-not-found.enable = lib.mkForce false;
  programs.fuse.userAllowOther = lib.mkForce true;

  services.fprintd = {
    enable = true;
    package = pkgs.fprintd-tod;
    tod = {
      enable = true;
      driver = pkgs.libfprint-2-tod1-goodix;
    };
  };

  systemd.services.NetworkManager-wait-online.enable = lib.mkForce false;

  environment.systemPackages = with pkgs; [dmidecode];
}
