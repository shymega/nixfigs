# SPDX-FileCopyrightText: 2023-2026 Dom 'shymega' Rodriguez <shymega@shymega.org.uk>
#
# SPDX-License-Identifier: GPL-3.0-only
{
  inputs,
  pkgs,
  lib,
  config,
  ...
}: {
  imports = with inputs; [
    ./hardware-configuration.nix
    ../../modules/nixos/alarm-clock.nix
    ../../modules/nixos/brightness-reset.nix
    ../../modules/nixos/restic-backup.nix
    ../../modules/nixos/window-managers.nix
    nix-amd-ai.nixosModules.default
    nur-xddxdd.nixosModules.nix-cache-attic
    nur-xddxdd.nixosModules.qemu-user-static-binfmt
    nur-xddxdd.nixosModules.setupOverlay
    ucodenix.nixosModules.default
    breezy-desktop.nixosModules.default
  ];

  services.breezy-desktop.enable = true;

  nixfigs.brightness-reset.enable = true;

  nixfigs.resticBackup = {
    enable = false;
    bucket = "shymega-backups";
    excludeFile = "/home/dzrodriguez/.config/restic/exclude.txt";
    paths = [
      "/home/dzrodriguez"
      "/home/dzrodriguez/Documents"
      "/home/dzrodriguez/Multimedia"
      "/home/dzrodriguez/projects"
    ];
  };

  hardware.amd-npu = {
    enable = true;
    enableNPU = true;
    enableFastFlowLM = true;
    enableLemonade = true;
    enableROCm = true;
    enableVulkan = true;
    enableImageGen = true;
    lemonade.user = "dzrodriguez";
  };

  lantian.qemu-user-static-binfmt.enable = true;

  nixfigs.alarm-clock = {
    enable = true;
    onCalendar = "*-*-* 07:30:00";
    wakeOnly = true;
    forceSpeakers = false;
    blockBluetooth = false;
    inhibitPowerAndLid = false;
    bedtime = {
      enable = true;
      onCalendar = "*-*-* 01:30:00";
    };
  };

  networking = {
    hostName = "HEIMDALL-LINUX";
    hostId = "aa1cf1f3";
    usePredictableInterfaceNames = false;
  };
  zramSwap.enable = true;
  zramSwap.algorithm = "zstd";
  boot = {
    crashDump = {
      enable = true;
      # Default 128M is too tight: current kernel (bzImage) is ~16M and the
      # initrd is ~83M, leaving no room for kexec_file_load's placement/
      # alignment overhead -- it was failing every boot with
      # "kexec_file_load failed: Cannot assign requested address".
      reservedMemory = "256M";
    };
    binfmt = {
      emulatedSystems = [
        "aarch64-linux"
        "armv6l-linux"
        "armv7l-linux"
        "riscv64-linux"
        "wasm32-wasi"
        "wasm64-wasi"
      ];
    };
    supportedFilesystems = [
      "ntfs"
      "zfs"
    ];
    initrd = {
      supportedFilesystems = [
        "ntfs"
        "zfs"
      ];
      luks = {
        devices = {
          OS_CRYPTO = {
            device = "/dev/disk/by-label/OS_CRYPTO";
            preLVM = true;
            allowDiscards = true;
          };
          DATA = {
            device = "/dev/disk/by-label/DATA";
            preLVM = true;
            allowDiscards = true;
          };
        };
      };
      systemd.services = {
        rollback = {
          description = "Rollback ZFS datasets to a pristine state";
          wantedBy = ["initrd.target"];
          after = ["zfs-import-ztank.service"];
          before = ["sysroot.mount"];
          path = [config.boot.zfs.package];
          serviceConfig.Type = "oneshot";
          script = ''
            zfs rollback -r ztank/crypt/nixos/linux/local/root@blank || true
          '';
        };
      };
    };
    zfs = {
      extraPools = [
        "ztank"
        "zdata"
      ];
      # `zfs_cachyos` only exists on the CachyOS kernel's `kernelPackages`;
      # the `lts`/`lts-sway` specialisations below force `kernelPackages` to
      # `linuxPackages_6_18`, which lacks it. `?` only checks for the
      # attribute's existence without forcing it, so this stays safe to
      # evaluate under any `kernelPackages`, falling back to `pkgs.zfs` there.
      package =
        config.boot.kernelPackages.zfs_cachyos or pkgs.zfs;
    };

    kernelParams = let
      # Let the ARC flex between the floor and the cap; pinning min to max prevents
      # it shrinking when ROCm/NPU workloads and VMs need the memory.
      # 64 GiB RAM - 16 GiB APU VRAM = 48 GiB usable; cap ARC at half.
      zfs_arc_max = 24 * 1024 * 1024 * 1024;
      zfs_arc_min = 4 * 1024 * 1024 * 1024;
    in
      lib.mkAfter [
        "nohibernate"
        "zfs.zfs_arc_max=${toString zfs_arc_max}"
        "zfs.zfs_arc_min=${toString zfs_arc_min}"
        "microcode.amd_sha_check=off"

        # nixos-hardware's gpd.duo module sets this same connector with an
        # explicit "2880x1800" mode, which has no refresh/timing given --
        # the DRM cmdline parser CVT-generates one, and amdgpu rejects it
        # against the panel's EDID on every resume ("[drm] User-defined
        # mode not supported: ..."). mkAfter places this after that
        # module's kernelParams, so this connector-matching entry parses
        # last and overrides it: same orientation fix (panel is physically
        # mounted upside down), without the rejected forced mode.
        "video=eDP-1:panel_orientation=upside_down"

        # Reserve pstore/ramoops backing memory in a genuine e820 gap
        # (0xc7e180000-0xc7f1bffff, ~16MiB, unclaimed by System RAM or any
        # device) so a future oops/panic survives a reboot into
        # /sys/fs/pstore -> systemd-pstore.service. Re-verify this address
        # is still a free gap in `dmesg | grep BIOS-e820` if RAM/BIOS changes.
        "ramoops.mem_address=0xC7E180000"
        "ramoops.mem_size=0x400000"
        "ramoops.record_size=0x100000"
        "ramoops.console_size=0x100000"
        "ramoops.pmsg_size=0x100000"

        "amdgpu.dcdebugmask=0x10"
        "amdgpu.sg_display=0"

        "pcie_aspm=off"
      ];
    extraModprobeConfig = ''
      options kvm_amd nested=1
      options kvm ignore_msrs=1 report_ignored_msrs=0
      options ec_sys write_support=1
    '';
    kernelModules = ["ec_sys"];
    kernelPackages = pkgs.cachyosKernels.linuxPackages-cachyos-latest;
    kernel.sysctl = {
      "fs.inotify.max_user_watches" = "819200";
      "kernel.printk" = "3 3 3 3";
    };

    plymouth = {
      enable = true;
      theme = "Win2K";
      themePackages = with inputs;
      with pkgs; [win2k-plymouth.packages.${pkgs.stdenv.hostPlatform.system}.default];
    };

    loader = {
      limine = {
        enable = true;
        secureBoot.enable = true;
        maxGenerations = 3;
        extraConfig = ''
          interface_rotation: 180
        '';
        additionalFiles = {
          "efi/shell/shell.efi" = "${pkgs.edk2-uefi-shell}/shell.efi";
          "efi/memtest86/memtest86.efi" = "${pkgs.memtest86-efi}/BOOTX64.efi";
        };
        extraEntries = ''
          /+Alt OSes
                          // Windows 11
                          protocol: efi_boot_entry
                          entry: Windows Boot Manager
                          // Universal Blue Bazzite
                          protocol: efi_boot_entry
                          entry: Fedora
                          // CachyOS
                          protocol: efi_boot_entry
                          entry: Linux Boot Manager

                   /+Utilities
                          //UEFI Shell
                          protocol: efi
                          comment: Make sure secure boot is disabled before using any EFI utilites! -- Access the UEFI shell for troubleshooting and development
                          image_path: boot():/limine/efi/shell/shell.efi
                          //Memtest86
                          protocol: efi
                          comment: Make sure secure boot is disabled before using any EFI utilites! -- Diagnose system memory issues and stress-test RAM modules
                          image_path: boot():/limine/efi/memtest86/memtest86.efi
        '';
      };
      efi = {
        canTouchEfiVariables = true;
        efiSysMountPoint = "/boot/efi";
      };
      generationsDir.copyKernels = true;
      timeout = 6;
    };
  };

  systemd = {
    # Diagnostic for the blank-screen/power-cycle crashes: nothing was
    # petting the SP5100 TCO hardware watchdog (RuntimeWatchdogUSec was 0),
    # so a true kernel-level hang and an EC/firmware-initiated power cycle
    # were indistinguishable -- both show up identically as a silent reset
    # with an empty kernel ring buffer and an empty /sys/fs/pstore. Petting
    # it every 30s (half the SP5100's 60s timeout) means a hang that reaches
    # this far down will trip it instead. After the next crash, check
    # `wdctl /dev/watchdog0`'s BOOT-STATUS column: CARDRESET set confirms a
    # watchdog-triggered reset (kernel-level hang); still unset means the
    # power cycle originates below the OS (EC/firmware), independent of this.
    settings.Manager.RuntimeWatchdogSec = "30s";

    shutdownRamfs = {
      storePaths = ["${config.boot.zfs.package}/bin/zfs"];
      contents."/etc/systemd/system-shutdown/zfs-rollback" = {
        source = pkgs.writeShellScript "zfs-rollback-shutdown" ''
          #!/bin/sh
          ${config.boot.zfs.package}/bin/zfs rollback -r ztank/crypt/nixos/linux/local/root@blank || true
        '';
      };
    };
    services.power-thermal-snapshot = {
      description = "Log sensor/power state for crash correlation";
      serviceConfig = {
        Type = "oneshot";
        ExecStart = "${pkgs.lm_sensors}/bin/sensors";
      };
    };
    timers.power-thermal-snapshot = {
      description = "Periodic power-thermal-snapshot logging";
      wantedBy = ["timers.target"];
      timerConfig = {
        OnBootSec = "30s";
        OnUnitActiveSec = "30s";
        AccuracySec = "5s";
      };
    };
  };

  powerManagement = {
    enable = true;
  };

  hardware = {
    amdgpu.initrd.enable = true;
    gpd.duo = {
      audioEnhancement.enable = true;
    };
    graphics = {
      enable = true;
      enable32Bit = true;
      extraPackages = with pkgs; [
        # VA-API and VDPAU
        libva-vdpau-driver

        # AMD ROCm OpenCL runtime
        rocmPackages.clr
        rocmPackages.clr.icd
      ];
    };
    i2c.enable = false;
    sensor.iio = {
      enable = false;
    };
  };

  services = {
    fwupd.enable = true;
    # nixos-hardware's common/pc/laptop enables TLP whenever power-profiles-daemon
    # is off, and TLP's stock defaults kill turbo on battery and runtime-park the
    # NVMe. Disable it explicitly so it can never conflict with PPD.
    tlp.enable = pkgs.lib.mkForce false;
    # thermald drives Intel's DPTF; there's no such thing on this AMD APU, so it
    # would just be a dead service. Keep it off explicitly.
    thermald.enable = false;
    hardware.bolt.enable = true;
    zfs = {
      trim = {
        enable = true;
        interval = "Sun *-*-* 03:00:00";
      };
      autoScrub = {
        enable = true;
        interval = "Sun *-*-* 02:00:00";
      };
      autoSnapshot.enable = true;
    };
    xserver = {
      enable = true;
      videoDrivers = ["amdgpu" "displaylink"];
    };
    fstrim.enable = false;
    smartd = {
      enable = true;
      autodetect = true;
    };
    power-profiles-daemon.enable = true;
    udev = {
      extraRules = ''
        SUBSYSTEM=="power_supply", KERNEL=="AC", ATTR{online}=="0", RUN+="${pkgs.lib.getExe' pkgs.systemd "systemctl"} --no-block start battery.target"
        SUBSYSTEM=="power_supply", KERNEL=="AC", ATTR{online}=="1", RUN+="${pkgs.lib.getExe' pkgs.systemd "systemctl"} --no-block start ac.target"

        # Office mouse/keyboard
        ACTION=="add|change", SUBSYSTEM=="usb", ATTRS{idVendor}=="045e", ATTRS{idProduct}=="00cb", ATTR{power/autosuspend}="-1"
        ACTION=="add|change", SUBSYSTEM=="usb", ATTRS{idVendor}=="046d", ATTRS{idProduct}=="c31c", ATTR{power/autosuspend}="-1"

        # Thinkpad dock (WFH)
        SUBSYSTEM=="usb", ACTION=="add|change", ATTR{idVendor}=="17ef", ATTR{idProduct}=="30b4", SYMLINK+="docked", TAG+="systemd"

        # Thinkpad dock (office)
        SUBSYSTEM=="usb", ACTION=="add|change", ATTR{idVendor}=="17ef", ATTR{idProduct}=="30a9", SYMLINK+="docked", TAG+="systemd"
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

  environment.systemPackages = with pkgs; [
    dmidecode
    (writeShellScriptBin "heimdall-system-report" ''
      set -euo pipefail
      out="$HOME/heimdall-system-report.txt"
      {
        echo "=== HEIMDALL-LINUX system report ($(${lib.getExe' coreutils "date"} -u +%Y-%m-%dT%H:%M:%SZ)) ==="
        echo
        echo "--- Kernel ---"
        ${lib.getExe' coreutils "uname"} -a
        echo
        echo "--- BIOS/EC ---"
        sudo ${lib.getExe' dmidecode "dmidecode"} -s bios-vendor
        sudo ${lib.getExe' dmidecode "dmidecode"} -s bios-version
        sudo ${lib.getExe' dmidecode "dmidecode"} -s bios-release-date
        echo
        echo "--- System ---"
        sudo ${lib.getExe' dmidecode "dmidecode"} -s system-product-name
        sudo ${lib.getExe' dmidecode "dmidecode"} -s system-serial-number
        echo
        echo "--- amdgpu driver ---"
        ${lib.getExe' kmod "modinfo"} amdgpu | grep -E "^version|^srcversion" || true
      } >"$out"
      echo "Wrote $out"
    '')
  ];

  system.stateVersion = "26.05";

  programs.steam = {
    enable = true;
    package = pkgs.steam.override {
      extraEnv = {
        AMD_VULKAN_ICD = "RADV";
        GAMEMODERUN = "1";
        MANGOHUD = "1";
        MANGOHUD_CONFIG = "read_cfg,no_display";
        MESA_GLSL_CACHE_MAX_SIZE = "16G";
        MESA_SHADER_CACHE_MAX_SIZE = "16G";
        PROTON_ADD_CONFIG = "fsr4rdna3";
        PROTON_LOCAL_SHADER_CACHE = "1";
        VKD3D_CONFIG = "dxr,dxr11";
        WINEDLLOVERRIDES = "dinput8,dxgi,dsound=n,b";
        WINE_VK_VULKAN_ONLY = "1";
      };
      extraPkgs = pkgs':
        with pkgs'.python3Packages;
          [
            tkinter
            virtualenv
          ]
          ++ (with pkgs'; [
            python3
          ]);
    };
    remotePlay.openFirewall = true;
    dedicatedServer.openFirewall = true;
  };

  services.ucodenix = {
    enable = true;
    cpuModelId = "00B20F40";
  };

  # Keep off: this module drives ryzenadj, which doesn't correctly support the
  # AI 9 HX 370's PM table -- writes can land at the wrong offset and corrupt
  # unrelated SMU state on this exact chip.
  hardware.gpd.ppt.enable = lib.mkForce false;
}
