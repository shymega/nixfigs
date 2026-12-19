# SPDX-FileCopyrightText: 2023-2026 Dom 'shymega' Rodriguez <shymega@shymega.org.uk>
#
# SPDX-License-Identifier: GPL-3.0-only
{
  description = "Dom's Nixified Flake";

  outputs = inputs: let
    inherit (inputs) self;
    rolesModule = import ./nix-support/roles.nix;
    systemsModule = import ./nix-support/systems.nix {inherit inputs self;};
    hydraModule = import ./nix-support/hydra.nix {inherit self inputs;};
    githubActionsModule = import ./nix-support/github-actions.nix {
      inherit self inputs systemsModule;
    };
    buildsModule = import ./nix-support/builds.nix {inherit self inputs;};
    inherit (systemsModule) treefmtSystems;
    treeFmtEachSystem = f: inputs.nixpkgs.lib.genAttrs treefmtSystems (system: f inputs.nixpkgs.legacyPackages.${system});
    treeFmtEval = treeFmtEachSystem (
      pkgs: inputs.treefmt-nix.lib.evalModule pkgs ./nix-support/formatter.nix
    );
  in {
    inherit (rolesModule) roles;
    inherit (rolesModule) utils;
    nixpkgs-config = {
      allowUnfree = true;
      allowUnsupportedSystem = false;
      allowBroken = true;
      allowInsecurePredicate = _: true;
      segger-jlink.acceptLicense = true;
    };
    overlays = import ./overlays {
      inherit inputs;
      inherit (inputs.nixpkgs) lib;
    };
    deploy = import ./nix-support/deploy.nix {inherit self inputs;};
    templates = import ./templates {inherit inputs;};
    virtual = import ./src/virtual;
    homeConfigurations = import ./hosts/homes {inherit inputs;};
    nixosConfigurations = import ./hosts/nixos {inherit self inputs;};
    darwinConfigurations = import ./hosts/darwin {inherit self inputs;};
    hosts = with builtins; let
      lak = list:
        listToAttrs (
          map (v: {
            name = v.hostname or "home-manager-cfg";
            value = v;
          })
          list
        );
      raw = import ./hosts {inherit self inputs;};
    in
      lak (
        map (
          v:
            import v {
              inherit self inputs;
              inherit (raw) genPkgs mkHost;
            }
        )
        raw.enabled
      );
    packages = let
      inherit (inputs.nixpkgs) lib;
      mkPackages = system: let
        pkgs = import inputs.nixpkgs {
          inherit system;
        };
        hostImages = lib.concatMapAttrs (name: host:
          lib.optionalAttrs (host.pkgs.stdenv.hostPlatform.system == system) (
            let
              cfg = host.config;
              hasImages = (cfg ? nixfigs) && (cfg.nixfigs ? images);
              isoEnabled = hasImages && cfg.nixfigs.images.iso.enable;
              sdEnabled = hasImages && cfg.nixfigs.images.sd.enable;
              netbootEnabled = hasImages && cfg.nixfigs.images.netboot.enable;
              netbootConfig =
                if cfg ? system.build.netbootRamdisk
                then cfg
                else
                  (host.extendModules {
                    modules = ["${inputs.nixpkgs}/nixos/modules/installer/netboot/netboot.nix"];
                  }).config;
            in
              lib.optionalAttrs isoEnabled {
                "${name}-iso" =
                  cfg.system.build.isoImage or
                  (host.extendModules {
                    modules = ["${inputs.nixpkgs}/nixos/modules/installer/cd-dvd/iso-image.nix"];
                  }).config.system.build.isoImage;
              }
              // lib.optionalAttrs sdEnabled {
                "${name}-sd-image" =
                  cfg.system.build.sdImage or
                  (host.extendModules {
                    modules = ["${inputs.nixpkgs}/nixos/modules/installer/sd-card/sd-image.nix"];
                  }).config.system.build.sdImage;
              }
              // lib.optionalAttrs netbootEnabled {
                "${name}-netboot" = pkgs.linkFarm "${name}-netboot" [
                  {
                    name = "kernel";
                    path = netbootConfig.boot.kernelPackages.kernel.target;
                  }
                  {
                    name = "initrd";
                    path = "${netbootConfig.system.build.netbootRamdisk}/initrd";
                  }
                  {
                    name = "netboot.ipxe";
                    path = "${netbootConfig.system.build.netbootIpxeScript}/netboot.ipxe";
                  }
                ];
              }
          ))
        self.nixosConfigurations;
      in
        (inputs.shypkgs-public.packages.${system} or {})
        # armv6l-linux only carries host images; native armv6l builds are impractical.
        // lib.optionalAttrs (system != "armv6l-linux") {
          totp = pkgs.callPackage ./packages/totp {};
        }
        // hostImages;
    in
      inputs.shypkgs-public.forAllSystems mkPackages
      // {
        armv6l-linux = mkPackages "armv6l-linux";
      };

    inherit (hydraModule) hydraJobs;

    formatter = treeFmtEachSystem (pkgs: treeFmtEval.${pkgs.stdenv.hostPlatform.system}.config.build.wrapper);

    devShells = let
      inherit (systemsModule) forDevSystems;
    in
      forDevSystems (system:
        import ./nix-support/devshell.nix {
          inherit inputs self system;
          pkgs = inputs.nixpkgs.legacyPackages.${system};
        });

    checks = let
      inherit (systemsModule) forDevSystems;
    in
      builtins.mapAttrs (_system: deployLib: deployLib.deployChecks self.deploy) inputs.deploy-rs.lib
      // treeFmtEachSystem (pkgs: {
        formatting = treeFmtEval.${pkgs}.config.build.wrapper;
      })
      // forDevSystems (system: {
        pre-commit-check = import ./nix-support/checks.nix {
          inherit inputs system self;
          lib = inputs.nixpkgs.lib;
        };
      });

    inherit (githubActionsModule) githubActions;

    inherit (buildsModule) builds;
  };

  inputs = {
    # Core Nix ecosystem
    nixpkgs.url = "github:NixOS/nixpkgs?ref=nixos-26.11";
    nixpkgs-unstable.url = "github:nixos/nixpkgs?ref=nixpkgs-unstable";
    nixpkgs-shymega.url = "github:shymega/nixpkgs?ref=shymega/staging";

    # NixOS modules and hardware
    hardware = {
      url = "github:NixOS/nixos-hardware?ref=refs/pull/2058/merge";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    impermanence = {
      url = "github:nix-community/impermanence";

      inputs.home-manager.follows = "home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    nixos-wsl = {
      url = "github:nix-community/nixos-wsl";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    srvos = {
      url = "github:nix-community/srvos";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    nixos-generators = {
      url = "github:nix-community/nixos-generators";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Home management
    home-manager = {
      url = "github:nix-community/home-manager?ref=release-26.11";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # macOS support
    nix-darwin = {
      url = "github:LnL7/nix-darwin";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Security and secrets
    sops-nix = {
      url = "github:Mic92/sops-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Development tools
    agent-sandbox = {
      url = "github:archie-judd/agent-sandbox.nix";
      inputs.nixpkgs.follows = "nixpkgs-unstable";
    };
    devenv = {
      url = "github:cachix/devenv?ref=v2.4.0";
      inputs.nixpkgs.follows = "nixpkgs";

      inputs.git-hooks.follows = "git-hooks";
    };
    nix-ld = {
      url = "github:Mic92/nix-ld";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    the-nix-way = {
      url = "github:the-nix-way/dev-templates/e3092a09d610a1fe5777478ed8c770565e77f7b0";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    nix-alien = {
      url = "github:thiagokokada/nix-alien";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    nix-index-database = {
      url = "github:Mic92/nix-index-database";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    git-hooks = {
      url = "github:cachix/git-hooks.nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    treefmt-nix = {
      url = "github:numtide/treefmt-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    _1password-shell-plugins = {
      url = "github:1Password/shell-plugins";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Deployment
    deploy-rs = {
      url = "github:serokell/deploy-rs";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # System customization
    stylix = {
      url = "github:danth/stylix?ref=release-26.11";
      inputs = {
        nixpkgs.follows = "nixpkgs";
        nur.follows = "nur";
      };
    };
    base16-schemes = {
      url = "github:SenchoPens/base16.nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Desktop environment
    hyprland.follows = "hyprnix/hyprland";
    hyprland-plugins = {
      url = "github:hyprwm/hyprland-plugins?ref=v0.57.0";
      inputs.hyprland.follows = "hyprland"; # Prevents version mismatch.
    };
    split-monitor-workspaces = {
      url = "github:zjeffer/split-monitor-workspaces?ref=v0.57.2";
      inputs.hyprland.follows = "hyprland";
    };
    hypr-dotw2k = {
      url = "github:shymega/hypr-dotw2k";
      inputs.hyprnix.follows = "hyprnix";
      inputs.home-manager.follows = "home-manager";
      inputs.hyprland-plugins.follows = "hyprland-plugins";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.snappy-switcher.follows = "snappy-switcher";
    };
    nix-flatpak = {
      url = "github:gmodena/nix-flatpak?ref=v0.8.0";
    };
    snappy-switcher = {
      url = "github:OpalAayan/snappy-switcher?ref=v4.5.0";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    nixfigs-wallpapers = {
      url = "github:shymega/nixfigs-wallpapers";
      flake = false;
    };

    # Package repositories
    nur = {
      url = "github:nix-community/NUR";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    nur-xddxdd = {
      url = "github:xddxdd/nur-packages";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.nix-cachyos-kernel.follows = "nix-cachyos-kernel";
      inputs.nix-index-database.follows = "nix-index-database";
      inputs.treefmt-nix.follows = "treefmt-nix";
    };

    # Nix alternatives
    # Lix is included in Nixpkgs.
    determinate.url = "https://flakehub.com/f/DeterminateSystems/determinate/*";

    # Specialized tools
    ucodenix = {
      url = "github:e-tho/ucodenix";
    };

    # Personal packages and configs
    shypkgs-private = {
      url = "github:shymega/shypkgs-private-dummy";
    };
    shypkgs-public = {
      url = "github:shymega/shypkgs-public";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    shyemacs-cfg = {
      url = "github:shymega/emacs-cfg";
      inputs = {
        nixpkgs.follows = "nixpkgs";
        home-manager.follows = "home-manager";
      };
    };

    # Editor configs
    gitalias = {
      url = "github:GitAlias/gitalias";
      flake = false;
    };
    nix-doom-emacs-unstraightened = {
      url = "github:marienz/nix-doom-emacs-unstraightened";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Shell plugins
    op-password-shell-plugins = {
      url = "github:1Password/shell-plugins";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # CachyOS Kernels (And ZFS)
    nix-cachyos-kernel.url = "github:xddxdd/nix-cachyos-kernel?ref=release";

    # Private configs (dummy repos)
    nixfigs-secrets = {
      url = "github:shymega/nixfigs-secrets?ref=sops-nix";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.sops-nix.follows = "sops-nix";
    };
    nixfigs-secrets-work = {
      url = "github:shymega/nixfigs-secrets-work?ref=sops-nix";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.sops-nix.follows = "sops-nix";
    };
    nixfigs-networks = {
      url = "github:shymega/nixfigs-networks?ref=network-env-secrets";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    nixfigs-virtual-private = {
      url = "github:shymega/nixfigs-virtual-private";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Non-flake inputs
    nixos-flake-registry = {
      url = "github:NixOS/flake-registry";
      flake = false;
    };

    # M365 Authentication
    himmelblau = {
      url = "github:himmelblau-idm/himmelblau?ref=4.0.11";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Overlays
    dzr-taskwarrior-recur = {
      url = "github:shymega/dzr-taskwarrior-recur";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    breezy-desktop = {
      url = "git+https://github.com/shymega/breezy-desktop?ref=shymega/add-nix-flake-support";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    nix-openclaw = {
      url = "github:openclaw/nix-openclaw";
      inputs.home-manager.follows = "home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    # Not followed: this fork pins its own nixpkgs (nixos-unstable) directly
    # rather than aliasing hyprland/nixpkgs, and that pin feeds the whole
    # hypr* ecosystem (aquamarine, hyprutils, hyprland itself, ...), which is
    # built/tested against it.
    hyprnix = {
      url = "github:shymega/hyprnix?ref=shymega/nix-gcc-stdenv-fixes";
    };
    win2k-plymouth = {
      url = "github:shymega/Win2K-Plymouth";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    nix-amd-ai.url = "github:noamsto/nix-amd-ai";
    atuin = {
      url = "github:atuinsh/atuin?ref=v18.28.0";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    waybar = {
      url = "github:Alexays/Waybar?rev=5be86bc23f09cb9ae8d73cff5c56aa50c669e1cc";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };
}
