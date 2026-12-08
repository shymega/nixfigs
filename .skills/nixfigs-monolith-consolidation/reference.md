# Reference: sops-nix secrets and network profiles

## Target mapping (from PLAN.md)

| Source repo | Destination |
|---|---|
| `nixfigs-helpers` | `lib/`, `nix-support/{formatter,checks,devshell}.nix` |
| `nixfigs-roles` | `nix-support/roles.nix` |
| `nixfigs-pkgs` | `packages/`, `overlays/`, `flake.nix` (`nixpkgs-config`) |
| `nixfigs-common` | `src/modules/{core,nixos,darwin}/` |
| `nixfigs-homes` | `src/homes/`, `hosts/homes/`, `src/modules/home/` |
| `nixfigs-hypr` | `src/modules/home/{hypr,waybar,swaync,kanshi,win2k,wpaperd,...}`, `packages/`, `overlays/` |
| `nixfigs-public` | `hosts/declarations/`, `src/systems/`, `src/modules/nixos/` |
| `nixfigs-work` | same, scoped/audited |
| `nixfigs-devenvs` | `templates/`, flake `templates` output |
| `nixfigs-doom-emacs` | `config/doom-emacs/` |
| `nixfigs-wallpapers` | assets or pinned input |
| `nixfigs-virtual` | `virtual/` or `src/virtual/` |
| `nixfigs-nur` | only if content exists |

Keep external: `../nixfigs`, `../nixfigs-work-container`, `../nixfigs-*-private`, `../shypkgs-private`, `../nixfigs-secrets*`, `../nixfigs-networks`, `../hypr-dotw2k`.

## Secrets repo: agenix -> sops-nix

`flake.nix` inputs:

```nix
nixfigs-helpers = {
  url = "github:shymega/nixfigs-helpers";
  inputs.nixpkgs.follows = "nixpkgs";
};
sops-nix = {
  url = "github:Mic92/sops-nix";
  inputs.nixpkgs.follows = "nixpkgs";
};
```

Module wiring:

```nix
# system secrets
sops.age.sshKeyPaths = ["/etc/ssh/ssh_host_ed25519_key"];
sops.secrets.<name>.sopsFile = ./<name>.yaml;
# user secrets (Home Manager)
sops.age.sshKeyCmd = "cat /home/<user>/.ssh/<key>";
sops.secrets.<name>.sopsFile = ./<name>.yaml;
```

`.sops.yaml` creation rule:

```yaml
creation_rules:
  - path_regex: ".*\\.yaml$"
    age:
      - age1...
```

Delete the old `secrets.nix` files (agenix recipients source) and move distribution into `hosts.nix` (`hosts.<name>.roles`, `secretRoles.<secret>`).

## Recipients

```sh
ssh-to-age -i /etc/ssh/ssh_host_ed25519_key.pub
ssh-to-age -i ~/.ssh/id_ed25519.pub
age-keygen -y < age-private-key
```

## NetworkManager profiles

Each literal secret becomes a unique placeholder:

```nix
wifi-security = {
  key-mgmt = "wpa-psk";
  psk = "$NETWORK_<PROFILE_SLUG>_PSK";
};
```

Slug: uppercase, non-alphanumerics -> `_`. One variable per profile+field. Keep public/guest profiles (including employer guest Wi-Fi) in `free-wifi.nix`; work-only ones in `work.nix`.

## Encrypt and verify env secret

```sh
# plaintext first:
# network_manager_env: |
#   NETWORK_FOO_PSK="value"
sops --config secrets/system/.sops.yaml --encrypt --in-place secrets/system/network_manager_env.yaml
```

Personal host decrypt (temp key file, then delete):

```sh
tmp=$(mktemp /tmp/opencode/agekey.XXXXXX); chmod 600 "$tmp"
sudo -n ssh-to-age -private-key -i /etc/ssh/ssh_host_ed25519_key > "$tmp"
SOPS_AGE_KEY_FILE="$tmp" nix shell nixpkgs#sops --command sops -d secrets/system/network_manager_env.yaml > /tmp/opencode/decrypted.yaml
rm -f "$tmp" /tmp/opencode/decrypted.yaml
```

Work recipient check (cannot decrypt on a personal host):

```sh
nix shell nixpkgs#sops --command sops -s secrets/system/network_manager_env.yaml
```

## Monolith wiring

```nix
nixfigs-secrets = {
  url = "github:shymega/nixfigs-secrets?ref=sops-nix";
  inputs.nixpkgs.follows = "nixpkgs";
  inputs.sops-nix.follows = "sops-nix";
};
nixfigs-networks = {
  url = "github:shymega/nixfigs-networks?ref=network-env-secrets";
  inputs.nixpkgs.follows = "nixpkgs";
};
```

```nix
networking.networkmanager.ensureProfiles = {
  profiles = inputs.nixfigs-networks.networks.all;
  environmentFiles =
    lib.optionals (config.sops.secrets ? network_manager_env) [config.sops.secrets.network_manager_env.path]
    ++ lib.optionals isWork [config.sops.secrets.network_manager_work_env.path];
};
```

Work host: import `inputs.nixfigs-secrets-work.system` in that host's `extraModules`.

## Formatter exclusions for encrypted files

```nix
# treefmt module
settings.global.excludes = [ "**/network_manager_env.yaml" ];
# git-hooks
excludes = ["^/secrets/system/network_manager_env\\.yaml$"];
```

## sops.templates

Renders a plaintext file at activation, substituting `config.sops.placeholder.<name>`:

```nix
sops.templates."ldap-bind.conf" = {
  content = ''
    bindPW ${config.sops.placeholder.codethink_ldap_creds}
  '';
  mode = "0400";
  owner = "myservice";
  restartUnits = ["myservice.service"];
};
```

Prefer native `*PasswordFile`/`passwordCommand`/env-file or systemd `LoadCredential` over templates.

## Credential hardening for reused passwords

When one password serves multiple consumers (e.g. mbsync + LDAP bind):

- Recommend splitting: read-only LDAP bind/service account, app password or OAuth2 for mail.
- Keep separate sops secrets per consumer scope; rotate together if unsplit.
- mbsync: `passwordCommand = "cat ${config.sops.secrets.email_sync_srvpwd.path}"`, never `password`.
- LDAP: `*PasswordFile`/env file or a `0400` template; enforce LDAPS/StartTLS with cert validation.
- Set `mode = "0400"`, explicit owner/group, `restartUnits`/`reloadUnits`; sandbox consumer units; disable debug logging of credentials.

## Lock and verify

```sh
nix flake lock --update-input nixfigs-networks --update-input nixfigs-secrets --update-input nixfigs-secrets-work
nix fmt -- --ci
nix flake check --no-build
nix eval --json '.#nixosConfigurations.<host>.config.networking.networkmanager.ensureProfiles.environmentFiles'
reuse lint
```

## Commit style

```text
feat(secrets): add network manager env secret

Assisted-by: OpenCode <noreply@opencode.ai>
```

Types: `feat`, `fix`, `chore`, `refactor`, `docs`.
