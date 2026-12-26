# AGENTS.md

This repository contains the NixOS system configuration (managed with a flake) for `iHsin`, including system-level NixOS configuration and Home Manager user configuration. Conventions for AI coding agents:

## Overview

- Target host: `nixos` (hostname `iHsin-Blackbox`, user `ihsin`)
- Desktop: KDE Plasma 6 + Wayland (SDDM), fcitx5 input method, PipeWire audio
- Secrets: sops-nix (`secrets.yaml` + `/var/lib/sops-nix/key.txt`)
- Kernel: external `nix-cachyos-kernel` flake overlay
- Custom packages/modules: `itsusinn-nixpkgs` git submodule overlay and NixOS modules (**put maintainable packages and system-level modules there**) + this repo's `pkgs/` (temporary/one-off packaging only)

## Key Files

- `flake.nix` / `flake.lock`: flake inputs (nixpkgs, home-manager, sops-nix, cachyos kernel, `itsusinn-nixpkgs`) and `nixosConfigurations.nixos`
- `configuration.nix` imports the host modules and owns system defaults, package policy, users, sops-nix defaults, swap/zswap, systemd-oomd and Podman.
- `system/boot.nix` owns the kernel, Limine, Secure Boot and disk overrides. The Limine menu limit is independent of the age-based system profile cleanup.
- `system/desktop.nix` owns KDE, SDDM, input, audio, fonts, printing, OBS and the RustDesk desktop account. RustDesk runs before login. SDDM uses password login and KDE's native PAM integration unlocks KWallet.
- `system/network.nix` owns host networking, proxy, Clash Verge and the EasyTier secret template. `system/gaming.nix` owns Steam, Gamescope and GameMode.
- `home.nix` owns the Home Manager profile and packages (including rustup). `home/shell.nix` configures Git and shells. `home/desktop.nix` manages XDG settings, autostart, Baloo, OOM notifications and `home/MangoHud.conf`. Leave wallet preferences to KDE.
- `hardware-configuration.nix` is generated. Regenerate and review it only when hardware or partitions change.
- Edit encrypted EasyTier settings in `secrets.yaml` with `just sops`. Keep plaintext secrets and age/Secure Boot private keys outside Git and the Nix store.
- `justfile` defines the operational commands below. Update `README.md` when restoration steps, external state, or maintenance commands change.

## Reusable Packages and Modules

- Keep host-specific choices under `system/`. Implement reusable NixOS modules in `itsusinn-nixpkgs/nixos/<name>/module.nix`. The default module discovers them automatically. Export standalone entries in the submodule's `flake.nix` for explicit imports by the parent, as with `fake-windows` and `rustdesk-drm`.
- Maintained packages belong in `itsusinn-nixpkgs/pkgs/<name>/package.nix`. The overlay discovers them by directory name. Reserve parent `pkgs/<name>/default.nix` for temporary experiments imported via `pkgs.callPackage`.
- Stage new files in the appropriate repository. Test unpublished submodule changes from the parent with `nix build .#nixosConfigurations.nixos.config.system.build.toplevel --no-link --override-input itsusinn-nixpkgs "path:$PWD/itsusinn-nixpkgs" --no-write-lock-file` in Bash.
- Commit and push the submodule to `origin`, then run `nix flake update itsusinn-nixpkgs` in the parent. Check that the locked revision matches the submodule HEAD, run `just build` without overrides and commit the submodule pointer and `flake.lock` together in the parent. The GitHub input cannot see local-only commits.

## Common Commands

```bash
# Build the system closure without sudo, activation, a result link, or a commit
just build

# Deployment commands require sudo and explicit user authorization
just test    # Activate temporarily, keeping the boot default
just switch  # Activate now and set the boot default
just boot    # Set the boot default only (also available as just reboot)

# Optional commit after successful deployment. Stage and review the intended changes first.
git diff --cached
just switch "feat(gaming): add MangoHud performance monitoring"
# For a boot-only change, use this instead
just boot "feat(boot): update the CachyOS kernel"

# Update flake inputs
just update

# Run these separately and only on request
just clean  # Prune non-current system generations older than 7 days
just gc     # Collect unreachable store objects, preserving all profile history

# Edit sops-encrypted file (requires /var/lib/sops-nix/key.txt)
just sops
```

## Git Commit Conventions

- **After every task that changes files, agents must validate and commit their own changes before finishing, without asking for user confirmation.** Make a separate commit for each logical change. Report the commits and validation results. Do not create empty commits for read-only tasks. This does not authorize system activation or pushing the parent repository. Follow the submodule publishing workflow below.
- Write commit subjects and bodies in English in both repositories. Use Conventional Commits in the form `type(scope): description`, for example `fix(ntfs): prevent mount checks from blocking Plasma startup`.
- Choose a type such as `feat`, `fix`, `refactor`, `perf`, `docs`, `chore`, or `revert`. Use the affected area as the scope, such as `boot`, `desktop`, `gaming`, `network`, `dev`, `home`, `pkgs`, or `flake`.
- Keep each commit focused on one logical change. Explain the purpose in the subject and add rationale and trade-offs in the body for complex changes. Avoid timestamps and generic rebuild messages.
- Stage only relevant paths or hunks with `git add -- <paths>` or `git add -p`. Review `git diff --cached` before committing. Preserve unrelated staged work and exclude it from the commit.
- Build and deployment recipes never stage files. Only `just switch "message"` and `just boot "message"` (including the `reboot` alias) request a commit of **all staged changes** after successful deployment. Omit the message if unrelated work is staged. An empty index diff skips the commit. If the staged contents change during deployment, the recipe reports success of the deployment and exits with an error before committing.
- Flake builds use the working copies of tracked files, including unstaged edits. Check `git diff` as well as `git diff --cached` to understand any differences between the deployment and the commit.

## Conventions and Notes

- Follow the existing two-space Nix indentation and use Chinese comments where helpful.
- Stage new files needed by the flake before evaluation. Untracked files are excluded from the Git source.
- **Use `just build` for validation.** Run `just test`, `just switch`, or `just boot` (alias `just reboot`) only when the user explicitly asks for the corresponding system change. Both `just` and `just --list` list available commands.
- Preserve existing unstaged/staged changes; only modify files relevant to the task. Never run `git reset --hard`, `git checkout -- .`, or overwrite unrelated changes.
- Never reveal or print secrets. Use the encrypted workflows listed above.
- Do not change `system.stateVersion` / `home.stateVersion` or `hardware-configuration.nix` casually.
- Put system-wide packages in `configuration.nix` under `environment.systemPackages`; prefer Home Manager packages in `home.nix` under `home.packages` for user apps; use a Home Manager package for desktop apps so desktop entries are generated.
- **Home Manager is user-level only**: system-level behavior (kernel sysctl, networking/dhcpcd, systemd services, udev, bootloader, etc.) cannot be declaratively managed by Home Manager; extract reusable pieces into NixOS modules in `itsusinn-nixpkgs/nixos/<name>/module.nix` instead (see the `fake-windows` module).
- When packaging official Linux `.deb`/AppImage GUI apps on NixOS, prefer repackaging with nixpkgs native libraries (e.g. WebKitGTK 4.1) and a wrapper over running the AppImage directly, to avoid white screens/scaling issues on KDE Wayland; see `itsusinn-nixpkgs/pkgs/cc-switch/package.nix` as an example.
- In sandboxed/unprivileged environments `sudo` may be unavailable; if you cannot switch the system, finish the config changes and validate with a build, then tell the user to run `just switch`.
