---
name: nixfigs-monolith-consolidation
description: Execute the PLAN.md-driven consolidation of sibling nixfigs-* flakes into the nixfigs monolith, including secrets/network migration to sops-nix, verification, and logical commits. Use when the task says to implement PLAN.md, merge nixfigs-* repos into the monolith, or migrate nixfigs secrets/networks.
---

# nixfigs monolith consolidation

## Start here

1. Read `PLAN.md` in full. It is the source of truth for scope, mapping, workflow and order.
2. Inspect the tree, flake inputs, and sibling repos **before** editing.
3. Present the concrete approach to the user, then implement.

The trigger task in this repo was: *"Implement the Plan described in @PLAN.md, but before, tell me how you plan to do it."*

## Ground rules (choices made)

- **Plan-driven.** Follow `PLAN.md`'s goals, out-of-scope list, target mapping and suggested order. Do not pull in out-of-scope/private repos.
- **Incremental.** One repo or logical group per step; commit as you go; squash/rebase into logical, composable commits at the end.
- **Back up before mass edits.** Verify the backup exists (e.g. `nixfigs-refactor-mk-v.backup-*`) before touching hundreds of files.
- **Monolith commits only when asked.** Earlier work left the tree uncommitted; commit only after the user requests it.
- **Sibling repos are separate.** For `nixfigs-secrets*`/`nixfigs-networks`, create a branch, commit, and push when asked; no PR unless asked.
- **Work secrets stay work-scoped.** Import work secrets only on `ct-lt-2506-nixos` (`work` role).
- **Wiring-only payload migration.** Convert module wiring from agenix `.age` to sops `.yaml`; do not decrypt/re-encrypt existing payloads. Report that activation fails until payloads are converted.
- **Never print secret values.** Check counts, decryptability, and recipients only.
- **REUSE is enforced.** Every new file needs an SPDX header or `.license` sidecar; the repo uses `GPL-3.0-only` and has `LICENSES/GPL-3.0-only.txt`.
- **Nix style.** Follow the repo `nix-formatting` skill: `alejandra`/`nix fmt`, SPDX headers, terse modules.
- **Commit trailer.** `Assisted-by: OpenCode <noreply@opencode.ai>`.

## Workflow

### 1. Inventory and baseline

```sh
git status --short
git log --oneline -5
ls ..                       # sibling nixfigs-* repos
nix flake metadata --json > /tmp/opencode/flake-meta.json
```

Note the baseline HEAD and the number of uncommitted paths. Record known pre-existing failures from `nix flake show`/`nix flake check` so you can distinguish regressions later.

### 2. Integrate the siblings (PLAN.md order)

Suggested order: helpers/roles -> pkgs -> common -> homes/hypr -> public/work -> devenvs/doom -> wallpapers/virtual/nur.

For each repo:

- **Snapshot copy** (preferred when structure diverged): copy only needed content, excluding `.git`, `.direnv`, `flake.lock`, generated/irrelevant dirs; place into the mapped destination.
- **Preserve history** (optional): `git subtree add --prefix=vendor/nixfigs-<name> ../nixfigs-<name> <ref> --squash`, relocate, then remove the staging prefix.
- **Reconcile conventions** (`lib` vs `libx`, `genPkgs`, `hostType`/`hostRoles`, HM embedding, module args) instead of blindly copying.
- **Dedupe** overlapping modules, packages, overlays and patches to one canonical implementation.

### 3. Wire into the monolith

- Update imports/module lists, `hosts/declarations`, `src/systems`, `src/homes`, and `flake.nix` outputs.
- Replace `inputs.nixfigs-*` usages for integrated repos with local paths/modules.
- Keep out-of-scope/private repos external with follows as required.

### 4. Fix evaluation blockers iteratively

Run the check, read the first real error, fix, repeat. See the pitfalls below for the ones hit in this session.

### 5. Migrate secrets and networks to sops-nix

Follow `reference.md`:

- Secrets repos: `agenix` -> `sops-nix`, `sops.secrets`, `hosts.nix`, `.sops.yaml`, `ssh-to-age` recipients.
- Networks: literal Wi-Fi/VPN secrets -> `$NETWORK_*` placeholders, encrypted env files per host category.
- Monolith: pin the sibling branches, wire `ensureProfiles.profiles` and `ensureProfiles.environmentFiles`.

### 6. Verify

```sh
nix fmt -- --ci
nix flake check --no-build
nix build --dry-run '.#homeConfigurations.home-manager-cfg.activationPackage'
nix build '.#packages.x86_64-linux.totp' --no-link
nix eval --json '.#templates' --apply 'builtins.attrNames'
reuse lint
git diff --check
```

Run targeted host builds where practical. Compare failures against the baseline and document anything pre-existing.

### 7. Finalize

- Remove unused flake inputs/follows and temporary staging paths.
- Update `README.md`/`docs/` for the monolithic layout.
- Rebase/squash into logical commits; include the trailer.

## Pitfalls hit in this session

- **`systems` shadowing**: a custom `systems` attr in `lib/default.nix` clobbered `pkgs.lib.systems`; rename it (`nixfigsSystems`).
- **Conditional imports**: `hypr-dotw2k` had to be imported unconditionally (`src/modules/home/win2k/default.nix`).
- **Duplicate HM modules**: remove repeated `op-password-shell-plugins.hmModules.default` imports from personal/work home configs.
- **REUSE drift**: rewrite `Apache-2.0` identifiers to `GPL-3.0-only`, add the license text, and add sidecars for patches/JSON/Markdown.
- **actionlint/yamlfmt**: use shell arrays, quote `"$GITHUB_STEP_SUMMARY"`, group redirects, define YAML anchors like `&ssh_neo`.
- **Patch whitespace**: `git diff --check` flags trailing spaces in patch context lines; keep them because patch semantics require them.
- **Pre-commit check**: `nix run '.#checks.x86_64-linux.pre-commit-check'` can fail with `pre-commit-run: No such file or directory` while `nix build ... --no-link` succeeds and all hooks pass.
- **sops-nix assertions**: set `sops.gnupg.sshKeyPaths = []` when using `sops.gnupg.home`; otherwise evaluation fails.
- **Encrypted YAML**: exclude `network_manager_env.yaml` from treefmt and git-hooks or it gets reformatted/corrupted.
- **Secret name collisions**: `sops.secrets` is one namespace; use distinct names plus `key = "<yaml-key>"`.
- **SSH agent broken**: push over HTTPS with `GIT_CONFIG_GLOBAL=/dev/null git -c credential.helper='!gh auth git-credential' push https://github.com/<owner>/<repo>.git <branch>`.
- **First formatter run after an edit**: `nix fmt -- --ci` fails; run `nix fmt` once, then `--ci`.
- **Untracked files in eval**: `git add -N <file>`.

## Verification expectations

Not every check can be green in a wiring-only migration: missing sops payloads, pre-existing installer `image.extension` conflicts, and hosts missing from `hosts.nix` are expected. State clearly which failures are pre-existing, which are payload-related, and which are regressions.
