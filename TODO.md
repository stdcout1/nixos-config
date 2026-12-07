# TODO

Two independent tracks.

- **Track 1** — device separation: is the current shape still right? Research verdict + the
  cleanup that unblocks everything else.
- **Track 2** — get `desktop` running the `niri` branch: system layer, compositor wiring,
  desktop-specific behaviour, rollout.

Status as of branch `compositor-selection` (off `niri`). `- [x]` items are done and verified
with `nix flake check --no-build` plus the renders/diffs noted inline.

---

## Track 1 — Device separation: is what we have still the right shape?

**Verdict: keep the architecture, fix the seams. Do not migrate to a new pattern.**

Reasoning (checked against current sources, not memory):

- The setup already *is* the mainstream recommendation: one flake, `mkSystem` per host,
  per-host `user.nix` + `system.nix` + `oddities.nix` + generated
  `hardware-configuration.nix`, shared `modules/` behind opt-in `modules.<name>.enable`
  flags, Home Manager as a NixOS module with `useGlobalPkgs` + `useUserPackages`.
- Alternatives evaluated and rejected for 2 x86_64-linux machines:
  - **flake-parts / dendritic**: only pays off at 3+ hosts or mixed Darwin/standalone-HM;
    adds indirection and auto-import "magic" for no capability we lack. Revisit only if a
    third machine or a Mac enters the picture.
  - **Branch-per-device**: the current failure mode. `origin/desktop` + `origin/desktop-wip`
    diverged for a year and are now strict ancestors of `niri` — a year of desktop-only work
    is invisible on the integration branch. Kill the pattern.
  - **colmena / deploy-rs**: unnecessary at 2 hosts; `nixos-rebuild --target-host .. --build-host`
    covers remote activation.
- Real problems were the seams, not the shape:
  1. `home-manager` input did **not** `follows` nixpkgs → 8 nixpkgs nodes in `flake.lock`.
  2. `nixosConfigurations.desktop` had no real *system* layer.
  3. `config.desktop.enable` was declared by the **hyprland** module — a hidden cross-module coupling.
  4. Desktop/laptop visual config (outputs, lid switch) was hardcoded in the shared niri module.

### TODO

- [x] `flake.nix`: `home-manager.inputs.nixpkgs.follows = "nixpkgs";` — `flake.lock` updated
      ("Updated input 'home-manager/nixpkgs' … follows 'nixpkgs'"), both hosts eval.
- [x] Introduce `hosts/<host>/system.nix` as the per-host system layer (wired in `flake.nix`
      after `hardware-configuration.nix`). It now carries only `system.compositor`.
- [x] Move `options.desktop.enable` out of hyprland into a compositor-neutral
      `modules/desktop/` (also owns `wallpaperDir` + `sessionCommands` + the mutual-exclusion
      assertions). Hyprland is no longer required for desktop eval.
- [x] Hoist `awww-randomize` into `modules/desktop/` and point it at
      `~/stuff/pictures` (`~/flake/pics` is empty); empty-dir now sleeps instead of spinning.
- [x] Add `modules/nix/` — user-level nix client with `remoteBuilds = [ "desktop" ]` on the
      laptop, rendering `~/.config/nix/machines` (`ssh-ng://nasir@desktop`, `maxJobs 4`).
- [ ] Bump `adthand` + `hardware` pins (2025-02 / 2026-01 vintage) or add `follows` where the
      input allows it. `adthand` is only used for `packages.${system}.default`.
- [ ] Decide whether other inputs should also `follows` nixpkgs (`niri`, `nur`).
- [ ] Branch cleanup after Track 2 lands: port `origin/main`'s single commit `02fcfb0`
      (`modules/hyprland/hyprland_desktop.conf` — already superseded by this rewrite),
      fast-forward `main` to `niri`, delete `desktop` / `desktop-wip`.
- [ ] Optional: `nix flake check` in a pre-push hook or a tiny `justfile`
      (`check`, `switch-laptop`, `switch-desktop`) instead of remembering long commands.
- [ ] Optional: delete the dead files listed in `AGENTS.md` trap 9
      (`modules/system/hardware-configuration.nix`, `modules/waybar/{config,style.css}`,
      `tex/tex.nix`, `hosts/desktop/virt.nix`, `hosts/desktop/wlroots-nvidia.patch`).

### Compositor selection (the m00180 ask — done in code)

Requirement: hyprland stays available but optional; exactly one of niri|hyprland is enabled;
the chosen compositor pulls in its own dependencies automatically; hyprlock keeps the
laptop's config.

- [x] `system.compositor` option (`modules/system/default.nix`), set per host in
      `hosts/<host>/system.nix`.
- [x] `modules/system/configuration.nix` wires `programs.niri.enable` /
      `programs.hyprland.enable` from it, and greetd's session command
      (`niri-session` vs `start-hyprland`).
- [x] `modules/desktop/` asserts the two sources of truth agree, with readable failures:
      `modules.niri and modules.hyprland are mutually exclusive` and
      `hosts/<host>/system.nix sets system.compositor = "niri", but modules.niri.enable is false`.
- [x] Shared session list (`desktop.sessionCommands`) consumed by *both* compositors, so they
      start the same thing; niri appends `xwayland-satellite`, hyprland uses its built-in XWayland.
- [x] `modules/hypridle/default.nix` generates its config per compositor
      (`niri msg action power-off-monitors` vs `hyprctl dispatch dpms off`).
- [x] `hyprlock`: fingerprint auth is laptop-only (`!config.desktop.enable`); config otherwise
      unchanged from the laptop's.
- [x] waybar picks `niri/workspaces` or `hyprland/workspaces` from `osConfig.system.compositor`;
      battery is laptop-only.
- [x] Hyprland config is `hyprlang`-pinned, built from `hyprland.conf` (shared binds) +
      `hyprland_desktop.conf` (monitors + nvidia env) or `hyprland_laptop.conf` (lid switch).
- [ ] Decide: keep hyprland long-term, or delete `modules/hyprland/` once niri is trusted?
- [ ] Optional: `programs.waybar.systemd.enable = true` + the
      `systemctl --user reset-failed waybar.service` workaround under niri.
- [ ] `security.pam.services.hyprlock.text = "auth include login"` stays only while hyprlock is
      the locker. `swaylock-effects` is the alternative if hyprland is dropped.

---

## Track 2 — Desktop up to speed on the `niri` branch

Current reality: `nixosConfigurations.desktop` builds, and it is now a *desktop-shaped* config
— the shared laptop assumptions are gone.

Phase 0 — gate & safety net
- [x] `nix flake check --no-build` passes on both hosts — recorded as the baseline.
- [ ] Resolve the stale `/etc/nixos/configuration.nix`: delete it or symlink it to the flake
      output, so no one edits the 2023 copy by accident.
- [ ] On the desktop itself, confirm `git -C /home/nasir/flake status` + `git log --oneline -1`
      before touching anything (laptop and desktop may not be on the same commit).

Phase 1 — make niri a first-class NixOS citizen (both hosts)
- [x] Enable `programs.niri.enable` from `system.compositor`; niri-flake's NixOS module now
      runs (portal, polkit agent, keyring, PAM). Verified: niri-mode greetd uses
      `niri-session`, `xdg.portal.enable = true`.
- [x] Fix the idle/lock chain: hypridle config is generated with the right dpms command per
      compositor; hyprlock is the locker, with laptop-only fingerprint.
- [x] Replace the broken `spawn-at-startup` list: shared `desktop.sessionCommands` +
      niri-only `xwayland-satellite`; `awww-randomize` moved and pointed at a real path.
- [ ] Verify `adthand-dameon` really is the upstream binary name (it is:
      `/nix/store/...-adthand/bin/adthand-dameon`), leave it but note it.

Phase 2 — desktop-specific behaviour (the actual "bring desktop up to speed")
- [x] Split niri output/lid config per host: laptop keeps `eDP-1` @ scale 2 + lid hibernate;
      desktop gets `DP-2 { 1920x1080@144, position x=-1920 }` and
      `HDMI-A-1 { 1920x1080@144, position x=0 }`, and no lid handler.
      Verified by diffing `programs.niri.finalConfig` laptop vs desktop.
- [x] Desktop workspace→output mapping: `workspace "2" → DP-2`, `workspace "3" → HDMI-A-1`
      (niri's first used workspace is 2, matching the `Mod+1` → workspace 2 bind).
      `hyprland_desktop.conf` uses the same pairing (`workspace = 2, monitor:DP-2, default:true`).
- [x] `hyprland/workspaces` → `niri/workspaces` (chosen from `osConfig.system.compositor`).
- [x] Nvidia-under-niri env: `LIBVA_DRIVER_NAME`, `GBM_BACKEND`, `__GLX_VENDOR_LIBRARY_NAME`,
      `WLR_NO_HARDWARE_CURSORS` are now desktop-only in the niri module.
- [x] Align desktop `hosts/desktop/user.nix` module list: `hypridle` added, `nix` client added
      on the laptop only (desktop is the build target).
- [ ] Decide the remaining outcome questions: keep `steam`/`minecraft` and the VFIO GPU
      passthrough, or was that a phase that is over?
- [ ] Remove the i915 duplication: keep `nixos-hardware`'s `common-gpu-intel-disable` **or**
      `hosts/desktop/oddities.nix`'s `module_blacklist=i915`, not both.
- [ ] `hosts/desktop/virt.nix` (VFIO) and `hosts/desktop/wlroots-nvidia.patch`: delete or wire
      up deliberately; today they are dead files that look live.

Phase 3 — validate and land
- [x] `nix flake check --no-build`; dry-run build of both toplevels resolves.
- [x] Diff `programs.niri.finalConfig` laptop vs desktop and confirm the *intended* differences
      only: `eDP-1` replaced by `DP-2`/`HDMI-A-1`, 4 nvidia env vars added, lid-close removed,
      workspace→output mapping added, wallpaper path changed.
- [ ] Full build before ever running `switch`:
      `nix build --impure --expr '...(getFlake (toString ./.)).nixosConfigurations.desktop.config.system.build.toplevel'`
      (`nix build .#nixosConfigurations.desktop` does not work — see `AGENTS.md` trap 12).
- [ ] First activation on desktop:
      `sudo nixos-rebuild switch --flake .#desktop --target-host root@desktop --build-host localhost`
      from the laptop. Keep a known-good generation; test greetd → `niri-session` login,
      both external monitors, no lid switch, suspend/hibernate, lock (hyprlock, no fingerprint).
- [ ] After a stable desktop: fast-forward `main` to `niri`, delete `desktop`/`desktop-wip`,
      and keep the branch policy in `AGENTS.md`.

### Hyprland keybind mirror (m00211 — done, verified by the real parser)

`modules/hyprland/hyprland.conf` mirrors `modules/niri/default.nix`. The binds carry no markers
(see the no-comments rule in `AGENTS.md`), so read both files side by side when changing either.
Verified with `Hyprland --verify-config` (`config ok`), not just eval.

| niri | hyprland |
|---|---|
| `Mod+1..9` workspace 2..10, `Mod+0` workspace 11 | same numbers |
| `Mod+Shift+N` move window to workspace N+1 | `movetoworkspace` |
| `Mod+Ctrl+N` move window to workspace N+1 | `movetoworkspace` (same chord) |
| `Mod+Ctrl+arrows` focus monitor | `focusmonitor l/r/u/d` |
| `Mod+Shift+Ctrl+arrows` move window to monitor | `movewindow mon:<dir>` |
| `Mod+Space` tabbed column | `togglegroup` |
| `Mod+Comma`/`Mod+Period` consume/expel | `moveintogroup l` / `moveoutofgroup` |
| `Mod+Tab`/`Mod+Shift+Tab` | `changegroupactive f/b` |
| `Mod+R` preset width | `layoutmsg orientationcycle` (no width presets in master) |
| `Mod+C` center column | `centerwindow 1` |
| `Mod+Minus/Plus` width ±10% | `layoutmsg splitratio ±0.1` |
| `Mod+Shift+Minus/Plus` height ±10% | `layoutmsg swapwithmaster` (no per-window height) |
| `Mod+F` maximize | `fullscreen 1`, `Mod+Shift+F` → `fullscreen 0` |
| `Mod+V` floating, `Mod+Q` close, `Mod+Shift+M` quit | same |
| `Mod+L` lock, `Mod+T` foot, `Mod+D` fuzzel, `Mod+S` zathura | same |
| `Print`/`Mod+Print`/`Mod+Shift+S` screenshots | `screenshot copysave output/active/screen` |
| `Mod+Shift+P` power off monitors | `exec hyprctl dispatch dpms off` |
| media keys (wpctl/playerctl/brightnessctl) | same |
| — not in niri | `Mod+O` → scratchpad (niri's overview has no analogue) |
| `Mod+Ctrl+Home/End` column first/last | `Mod+Home` → `layoutmsg focusmaster`; `End` unbound |
| `Mod+Shift+Escape` shortcut inhibit, `set-window-height` | unbound, documented in comments |

- [x] Removed the duplicate `Mod+R` bind and the stale full-config `hyprland_desktop.conf`
      (which had drifted into a second source of truth for every bind).
- [x] `gestures:workspace_swipe*` (removed in hyprland 0.55.4) replaced with
      `gesture = 3, horizontal, workspace`.
- [ ] Live-test on a hyprland session: groups, `splitratio`, screenshots, dpms, media keys.

Open questions to settle while doing Phase 1/2:
- Keep `hyprland` at all, or fully remove it now that it is optional and mirrored?
- `hyprlock` vs `swaylock`: which locker is the long-term one under niri?
- Does the desktop still need `steam`/`minecraft` and the VFIO GPU passthrough?
