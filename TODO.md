# TODO

Two independent tracks.

- **Track 1** — device separation: is the current shape still right? Research verdict + the
  cleanup that unblocks everything else.
- **Track 2** — get `desktop` running the `niri` branch: system layer, compositor wiring,
  desktop-specific behaviour, rollout.

Status as of branch `compositor-selection` (off `niri`). Items are ticked only when verified
with `nix flake check --no-build` plus the render/diff/build noted inline.

Decisions taken (see the per-item notes for the evidence):

| Question | Decision |
|---|---|
| Architecture | keep: one flake, per-host dirs, shared opt-in modules |
| flake-parts / dendritic | no — revisit at 3+ hosts or a Mac |
| branch-per-device | no — killed; `main`/`vimtex`/`desktop`/`desktop-wip` were all ancestors of `niri` |
| colmena / deploy-rs | no — 2 hosts, switch by hand on the machine |
| hyprland | keep as an option, one compositor per host |
| locker | hyprlock only — it speaks `ext-session-lock`, works under niri |
| steam / minecraft | keep on desktop |
| VFIO passthrough | keep the module, not wired — revisit after the nixpkgs bump |
| remote builds | drop — `desktop` has no DNS entry, switching happens locally |

---

## Track 1 — Device separation

**Verdict: keep the architecture, fix the seams. Do not migrate to a new pattern.**

The setup already *is* the mainstream recommendation: one flake, `mkSystem` per host,
per-host `user.nix` + `system.nix` + `oddities.nix` + generated
`hardware-configuration.nix`, shared `modules/` behind opt-in `modules.<name>.enable` flags,
Home Manager as a NixOS module with `useGlobalPkgs` + `useUserPackages`. Alternatives
evaluated and rejected for 2 x86_64-linux machines: **flake-parts / dendritic** (pays off at
3+ hosts or mixed Darwin/standalone-HM), **branch-per-device** (the actual failure mode:
`origin/desktop` + `origin/desktop-wip` diverged for a year and are strict ancestors of
`niri`), **colmena / deploy-rs** (`nixos-rebuild` covers it).

The real problems were seams, not shape: a missing `follows` (8 nixpkgs nodes), no system
layer for `desktop`, `config.desktop.enable` declared by the *hyprland* module, and
desktop/laptop visuals hardcoded in the shared niri module.

### Seams — done

- [x] `flake.nix`: `home-manager.inputs.nixpkgs.follows = "nixpkgs";`
- [x] `hosts/<host>/system.nix` as the per-host system layer, imported in `mkSystem` after
      `hardware-configuration.nix`. It carries `system.compositor`.
- [x] `options.desktop.enable` moved out of hyprland into a compositor-neutral
      `modules/desktop/` (owns `wallpaperDir`, `sessionCommands`, the assertions).
- [x] `awww-randomize` hoisted into `modules/desktop/`, pointed at `~/stuff/pictures`
      (`~/flake/pics` was empty and is now gone); empty dir sleeps instead of spinning.

### Seams — decided

- [x] `hardware` and `nur` follow the root nixpkgs: lock went 32 → 30 nodes, and
      `hardware/nixpkgs` was a 2026-01 pin that eval never used.
- [x] **`niri` does *not* follow nixpkgs.** niri-flake's binary cache is keyed on *their*
      nixpkgs; following root would rebuild niri from Rust source on every bump. Instead keep
      root nixpkgs in step with `niri/nixpkgs` — currently identical (`567a49d`, 2026-06-16).
- [x] **`pi` and `adthand` do not follow either.** Both own their build environment; `adthand`
      pins a `cargoHash`, so a nixpkgs bump there means a new hash.
- [x] **`adthand` needs no bump**: the pin `9887af1` *is* the tip of
      `github:stdcout1/adthand/interval` and is one commit ahead of `main`.
- [x] `hosts/desktop/oddities.nix`'s `module_blacklist=i915` is the only effective i915
      blacklist. `nixos-hardware`'s `common-gpu-intel-disable` used `lib.mkDefault`, lost to
      the plain defs, and contributed nothing on desktop (verified by injecting it into
      laptop: it added `cros-usbpd-charger`, not `i915`). Import dropped.
- [x] `programs.waybar.systemd.enable = true`; the `systemctl --user reset-failed` workaround
      is already inside niri 25.08's `niri-session`.
- [x] `.githooks/pre-push` runs `nix flake check --no-build` (13 s) with
      `core.hooksPath=.githooks`; bypass with `git push --no-verify`.

### Cleanup — done

- [x] Dead files deleted: `modules/system/hardware-configuration.nix`,
      `modules/waybar/{config,style.css}`, `tex/`, `hosts/desktop/wlroots-nvidia.patch`
      (targeted `wlroots_0_16`, which no longer exists in nixpkgs), the empty
      `modules/pcmanfm/` and `pics/`, and the root-owned 2023 `result` symlink.
- [x] Unused modules deleted: `modules/rofi-wayland/`, `modules/bemenu/`,
      `modules/jetbrains/`. rofi and bemenu were imported but enabled nowhere and no bind
      referenced them; fuzzel replaced both.
- [x] Branch cleanup: `origin/main` merged in (its one unique commit `02fcfb0` touched
      `exec-once = swww …` in `hyprland_desktop.conf`, which no longer has an `exec-once` at
      all), so `main` can now be fast-forwarded instead of force-pushed.

### Remaining

- [x] Branch cleanup finished: `main` fast-forwarded to `b53820a` and pushed (GitHub's default
      branch now carries the niri tree, so a fresh clone — including the desktop's — works);
      `niri` pushed; local `vimtex` and remote `desktop`, `desktop-wip`, `vimtex` deleted.
      Every branch was a verified ancestor of `niri`.
- [x] `/etc/nixos` is gone (deleted 2026-12-06). Nothing references it and NixOS needs no
      `NIX_PATH` for flakes; a bare `sudo nixos-rebuild switch` now fails with
      `error: file 'nixos-config' was not found in the Nix search path` instead of silently
      installing the 2023 tree. Boot-time fallback is the previous generation, not that file.
- [x] **`/etc/nix` restored** by `sudo nixos-rebuild switch --flake .#laptop` (same day). Bare
      `nix flake check --no-build` works again. The lesson worth keeping: `/etc/nix` holds
      `experimental-features = nix-command flakes`, so deleting it disables every flake command
      while `nixos-rebuild-ng` keeps working (it passes the flags itself) — the switch is the
      repair, and `NIX_CONFIG='experimental-features = nix-command flakes' nix …` is the
      stop-gap. The laptop now runs generation 444, which is the current flake tree.
- [ ] `hosts/desktop/virt.nix` (VFIO) is dead-by-design right now: `hardware-configuration.nix`
      imports `# ./virt.nix` and `# vfio.enable = false;` are both commented. Keep the file,
      revisit after the nixpkgs bump — see the note at the bottom of this file.

---

## Track 2 — Desktop up to speed on the `niri` branch

`nixosConfigurations.desktop` builds and is now a *desktop-shaped* config. What is left is
hardware validation, not configuration.

### Phase 1 — niri as a first-class NixOS citizen (both hosts) — done

- [x] `programs.niri.enable` from `system.compositor`; niri-flake's NixOS module runs
      (portal, polkit agent, keyring, PAM). greetd uses `niri-session`, `xdg.portal.enable = true`.
- [x] Idle/lock chain: hypridle config generated per compositor (`niri msg action
      power-off-monitors` vs `hyprctl dispatch dpms off`); hyprlock is the locker with
      laptop-only fingerprint.
- [x] `spawn-at-startup` = shared `desktop.sessionCommands` + niri-only `xwayland-satellite`.
- [x] `adthand-dameon` is the real upstream binary name (`/nix/store/…-adthand-1/bin/adthand-dameon`;
      their flake's `postFixup` renames `dameon`). The typo is upstream's, leave it.

### Phase 2 — desktop-specific behaviour — done

- [x] Outputs and lid split per host: laptop keeps `eDP-1` @ scale 2 + lid hibernate; desktop
      gets `DP-1 { 1920x1080@144, position x=-1920 }` and `HDMI-A-1 { 1920x1080@144, x=0 }`,
      no lid handler. Verified by diffing `programs.niri.finalConfigFile` laptop vs desktop.
- [x] Workspace→output mapping: `workspace "2" → DP-1`, `workspace "3" → HDMI-A-1`
      (niri's first *used* workspace is 2, matching `Mod+1`). `hyprland_desktop.lua` pairs
      the same two monitors.
- [x] `niri/workspaces` instead of `hyprland/workspaces`, chosen from
      `osConfig.system.compositor`.
- [x] Nvidia-under-niri env (`LIBVA_DRIVER_NAME`, `GBM_BACKEND`, `__GLX_VENDOR_LIBRARY_NAME`,
      `WLR_NO_HARDWARE_CURSORS`) is desktop-only.
- [x] Host module lists aligned; `hypridle` on both, `nix` client on the laptop only.

### Phase 3 — validate and land

- [x] `nix flake check --no-build` on both hosts.
- [x] Toplevel dry-build resolves for both compositors on both hosts.
- [x] `programs.niri.finalConfigFile` laptop vs desktop differs only as intended.
- [x] **Full closure build on the laptop**: `nixos-rebuild build --flake .#desktop` →
      `/nix/store/r7zrghl65zs901hr3624sdn221q676yd-nixos-system-desktop-26.11.20260616.567a49d`.
      The desktop closure now exists on this laptop; it is *not* in the desktop's store, so the
      switch there still builds (or substitutes) from cache.
- [ ] **Switch on the desktop itself**, not remotely — `desktop` does not resolve from the
      laptop (no DNS entry, no tailscale) so `--target-host`/`--build-host` cannot work:
      `git pull && sudo nixos-rebuild switch --flake .#desktop`.
      Keep a known-good generation; then test greetd → `niri-session` login, both external
      monitors at 144 Hz with the right positions, no lid handler, suspend/hibernate,
      lock (hyprlock, no fingerprint prompt), waybar under systemd
      (`systemctl --user status waybar`), awww wallpapers, audio and brightness keys.
- [x] `remoteBuilds` dropped from `hosts/laptop/user.nix` (`nix.enable` alone now): it wrote
      `ssh-ng://nasir@desktop` into `~/.config/nix/machines` for a host that does not resolve,
      so every laptop build stalled then fell back. `modules/nix/` keeps the option for when
      the desktop has a stable name; verified `buildMachines = []`, `distributedBuilds = false`
      and no `~/.config/nix/machines` is generated.
- [ ] `main` is already fast-forwarded; still keep the desktop's switch as its own step so a
      bad generation is attributable.

### Hyprland — kept as the alternate compositor

- [x] `modules/hyprland/hyprland.lua` mirrors `modules/niri/default.nix`; verified with
      `Hyprland --verify-config` (`config ok`), not just eval. No in-file markers, so read
      both files side by side. Mapping:

| niri | hyprland |
|---|---|
| `Mod+1..9` workspace 2..10, `Mod+0` workspace 11 | same numbers |
| `Mod+Shift+N` / `Mod+Ctrl+N` move window to workspace N+1 | `hl.dsp.window.move({ workspace = ... })` |
| `Mod+Ctrl+arrows` focus monitor | `hl.dsp.focus({ monitor = "l/r/u/d" })` |
| `Mod+Shift+Ctrl+arrows` move window to monitor | `hl.dsp.window.move({ monitor = "l/r/u/d" })` |
| `Mod+Space` tabbed column | `hl.dsp.group.toggle()` |
| `Mod+Comma` / `Mod+Period` consume/expel | `hl.dsp.window.move({ into_group = "left" })` / `{ out_of_group = true }` |
| `Mod+Tab` / `Mod+Shift+Tab` | `hl.dsp.group.next()` / `hl.dsp.group.prev()` |
| `Mod+R` preset width | `hl.dsp.layout("orientationcycle ...")` (master has no width presets) |
| `Mod+C` center column | `hl.dsp.window.center()` |
| `Mod+Minus/Plus` width ±10 % | `hl.dsp.layout("splitratio ±0.1")` |
| `Mod+Shift+Minus/Plus` height ±10 % | `hl.dsp.layout("swapwithmaster")` (no per-window height) |
| `Mod+F` maximize | `hl.dsp.window.fullscreen({ mode = "maximized", action = "set" })`; `Mod+Shift+F` → `mode = "fullscreen"` |
| `Mod+V` floating, `Mod+Q` close, `Mod+Shift+M` quit | same |
| `Mod+L` lock, `Mod+T` foot, `Mod+D` fuzzel, `Mod+S` zathura | same |
| `Print` / `Mod+Print` / `Mod+Shift+S` | `screenshot copysave output/active/screen` |
| `Mod+Shift+P` power off monitors | `hl.dsp.dpms({ action = "off" })` |
| media keys (wpctl / playerctl / brightnessctl) | same |
| `Mod+O` overview | not in niri: `hl.dsp.workspace.toggle_special()` (scratchpad) |
| `Mod+Ctrl+Home/End` column first/last | `Mod+Home` → `hl.dsp.layout("focusmaster")`; `End` unbound |
| `Mod+Shift+Escape`, `set-window-height`, dynamic cast | unbound under hyprland |

- [x] Removed the duplicate `Mod+R` bind and the stale full-config `hyprland_desktop.conf`
      that had drifted into a second source of truth for every bind.
- [x] Migrated to Hyprland 0.57 Lua: `modules/hyprland/hyprland.lua` replaces the old
      `hyprland.conf`; `configType = "lua"`; desktop/laptop Lua fragments are appended by
      `modules/hyprland/default.nix`. `focusmaster` is `hl.dsp.layout("focusmaster")`; the
      workspace gesture is `hl.gesture(...)`.
- [ ] Live-test on a hyprland session: groups, `splitratio`, screenshots, dpms, media keys.
- [ ] Revisit whether hyprland is still worth carrying once niri has been the only daily
      driver for a while. Deleting it means dropping `modules/hyprland/`,
      `system.compositor = "hyprland"` and the `start-hyprland` greetd branch.

---

## Herdr Core delegation

**Default to `hc-agents` + `hc-worktrees` for coding workers you want to see and steer.**
Keep `pi-subagents` for forked context, structured results, council, and pstack workflows.
Herdr Core and the desktop app are already enabled in `modules/pi/default.nix`.

- [ ] Add a Herdr Core template that runs the Home Manager-wrapped `pi` with
      `--model claude-code/claude-opus-5-5`. Launch it from the parent Pi terminal with
      `hc run --bg` in a disposable worktree. Verify that Opus answers, the child appears
      under the correct parent in the Herdr agent tree, and attach and steer both work.
- [ ] Give each writer its own branch and worktree. Require a handoff with the commit SHA
      and test results; an idle terminal is not a result. Review before integrating, stop
      the worker before removing its worktree, and preserve failed or dirty work.
- [ ] Upgrade `pi-subagents` separately once `0.91.0` is published: update
      `modules/pi/extensions/package.json`, `modules/pi/extensions/package-lock.json`,
      and `npmDepsHash` in `modules/pi/extensions/default.nix`. Verify pstack against the
      split tool API before switching and retest the [Opus fork fix](https://github.com/nicobailon/pi-subagents/pull/3461).
- [ ] Decide whether Pi-native jobs also need tree rows. If so, opt in with
      `options: { machine: "local", context: "fresh" }` and `cwd` set to an existing
      worktree. Point `PI_SUBAGENT_PI_BINARY` at the same wrapped `pi` and verify the
      child starts and returns its result. [Core placement](https://github.com/nicobailon/pi-subagents/pull/3352)
      cannot fork the parent chat or allocate a Pi-managed worktree (`worktree: true`).

---

## Last: update the pinned nixpkgs

The whole lock is ~6 months old (root nixpkgs `567a49d`, 2026-06-16, matching the running
26.11 generation; `pi` is 2026-11, `adthand` 2025-06). Do this **after** the desktop is
running the current branch, on its own branch, so a failure is attributable.

- [ ] `nix flake update` on a branch off `main`.
- [ ] `nixos-rebuild build --flake .#laptop` and `--flake .#desktop`; fix or accept the diffs.
- [ ] Re-check the things that a nixpkgs bump actually breaks here: niri/niri-flake pairing
      (`niri.overlays.niri` vs `mesa`), `nixos-hardware`'s framework profile, `hyprland` and
      `waybar` versions vs the pinned `configType = "lua"`, `cargoHash` in `adthand`
      if you ever bump that input, and unfree allowances in `hosts/laptop/oddities.nix`.
- [ ] Boot both machines on the new generation; keep the previous one selected.
- [ ] Only then revisit VFIO: `git diff` of nixpkgs 2026-06 → current for `vfio_pci`,
      `virtualisation.libvirtd` / OVMF changes, and re-enable `# ./virt.nix` in
      `hosts/desktop/hardware-configuration.nix` deliberately (with `vfio.enable = true`).
      The deleted `wlroots-nvidia.patch` is not part of this — `wlroots_0_16` is gone.
