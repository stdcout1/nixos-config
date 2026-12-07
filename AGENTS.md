# AGENTS.md

Personal NixOS + Home Manager flake for two machines:

- `laptop` — Framework 12th-gen Intel, 2x scale on eDP-1
- `desktop` — Intel iGPU disabled + NVIDIA RTX 4070 SUPER, DP-1 + HDMI-A-1

Everything user-facing is Home Manager; NixOS config is only hardware/services/security.
`main` is stale. **`niri` is the integration branch**; `compositor-selection` is the branch
that makes the compositor a per-host choice (see Branches).

## Quick commands

```bash
nix flake check --no-build                      # eval both hosts (fast gate)
nixos-rebuild dry-build --flake .#laptop         # eval + resolve the closure
nixos-rebuild switch --flake .#laptop            # apply locally
nixos-rebuild build --flake .#desktop            # build the other host here first
```

Each host is switched **on that host** (`git pull` + `nixos-rebuild switch`). There is no
remote activation: `desktop` has no DNS entry, and remote builds are off.

`nix flake check` passing does **not** mean the config is right — it only proves it evaluates.
Two cheap checks that catch real mistakes:

```bash
# render a compositor config and let the real parser judge it
# (hyprland binaries are wrappers: .Hyprland-wrapped / .waybar-wrapped are the real ones;
#  both hosts run niri, so force the hyprland module with extendModules first)
nix build --no-link --print-out-paths --impure --expr '
  let
    f = builtins.getFlake (toString ./.);
    lib = f.inputs.nixpkgs.lib;
    sys = f.nixosConfigurations.desktop.extendModules {
      modules = [
        { system.compositor = lib.mkForce "hyprland"; }
        { home-manager.users.nasir = {
            config.modules.niri.enable = lib.mkForce false;
            config.modules.hyprland.enable = lib.mkForce true;
          };
        }
      ];
    };
  in sys.config.home-manager.users.nasir.xdg.configFile."hypr/hyprland.lua".source' \
  | xargs -r env HYPR_CONFIG_DIR=/tmp /nix/store/*hyprland-0.57.2/bin/.Hyprland-wrapped --verify-config -c

# niri validates the generated KDL (`niri validate` with no -c reads the
# live config instead, and piping it makes nix fail with "Broken pipe")
nix build --no-link --print-out-paths --impure --expr 'let f = builtins.getFlake (toString ./.); in
  f.nixosConfigurations.desktop.config.home-manager.users.nasir.programs.niri.finalConfigFile' \
  | xargs -r niri validate -c
```

New files must be `git add`ed before any `nix` command — the flake is `git+file://` and Nix
refuses to see untracked paths ("Path ... is not tracked by Git").

## Layout

```
flake.nix                 inputs + mkSystem + nixosConfigurations.{laptop,desktop}
hosts/<host>/system.nix   system.compositor = "niri" | "hyprland"
hosts/<host>/user.nix     config.desktop.enable, compositor module, config.modules.*.enable
hosts/<host>/hardware-configuration.nix   generated, UUIDs, imports ./oddities.nix
hosts/<host>/oddities.nix hand-written machine quirks (unfree, kernel params, nvidia, sleep)
modules/default.nix       host-agnostic module import list (./desktop first)
modules/desktop/          shared session glue: desktop.enable, wallpaperDir, sessionCommands,
                          cross-module assertions, awww/awww-randomize
modules/system/default.nix   system.compositor option + the compositor→NixOS wiring
modules/system/configuration.nix   shared NixOS config (boot, net, pipewire, fonts, nix settings)
modules/niri/             programs.niri.settings (KDL schema API), binds helper
modules/hyprland/         hyprland home config; binds mirror modules/niri/default.nix
modules/nix/              user-level nix client (distributed build machines; off by default)
modules/waybar/, modules/scripts/, modules/xdg/, modules/theming/, ...
.githooks/pre-push        nix flake check --no-build (enable: core.hooksPath=.githooks)
```

Conventions:

- A module exposes exactly `options.modules.<name>.enable = mkEnableOption "<name>";`.
- Host differences belong in `hosts/<host>/*`, not in `if hostname == "..."` inside shared modules.
- New module → add `./name` to `modules/default.nix`, then enable it in the host `user.nix`.
- Use `programs.niri.settings` (typed/validated), not `programs.niri.config` raw KDL.
- **Write no comments in code.** No explanatory `#` lines, no per-line `# niri:` annotations,
  no section banners, no inline "why" comments in `.nix`, `.conf`, `.sh` or any other config.
  Nix `description = ''…''` on options is allowed (it is a value the tooling reads, not a
  comment). Rationale and cross-file relationships belong in `AGENTS.md` / `TODO.md`, which are
  the only place a maintainer should have to read. Boilerplate every file already had (e.g. the
  hyprland wiki URLs) stays; new commentary does not get added.

## Compositor selection (one, never both)

`hosts/<host>/system.nix` sets `system.compositor`; `hosts/<host>/user.nix` enables the
matching home module. Both are needed: `modules/desktop/default.nix` asserts they agree, so
enabling both modules or setting a compositor with no module fails eval with a readable message.

The compositor module owns its dependencies — hosts never wire these themselves:

| | niri | hyprland |
|---|---|---|
| NixOS module | `programs.niri.enable` (niri-flake) | `programs.hyprland.enable` (nixpkgs) |
| Portal | `xdg-desktop-portal-gnome` | `xdg-desktop-portal-hyprland` |
| Session cmd (greetd) | `niri-session` | `start-hyprland` |
| XWayland | `xwayland-satellite` (spawned by niri module) | built in (`programs.hyprland.xwayland.enable`) |
| Idle/brightness-off | `niri msg action power-off-monitors` | `hyprctl dispatch dpms off` |
| Bar workspaces | `niri/workspaces` | `hyprland/workspaces` |

The locker (`hyprlock`) and idler (`hypridle`) are shared; both are picked from
`osConfig.system.compositor` inside their modules. `modules/hypridle` generates the config
instead of shipping a static file, precisely because the dpms command differs per compositor.

## Known traps (verified, do not "fix" blindly)

1. **Hyprland keybinds mirror Niri, not hyprland defaults.** `modules/hyprland/hyprland.lua` is
   edited in lockstep with `modules/niri/default.nix`; the full mapping table lives in `TODO.md`.
   There are no in-file markers, so read both files side by side.
2. **Hyprland has no column model.** Niri's columns/tabs map onto hyprland *groups*
   (`hl.dsp.group.toggle`, `hl.dsp.window.move({ into_group = ... })`, `hl.dsp.group.next/prev`),
   and sizing maps onto master-layout `hl.dsp.layout(...)` (`orientationcycle`, `splitratio`,
   `swapwithmaster`). A few niri actions are intentionally unbound under hyprland: overview
   (uses scratchpad instead), column-last, `set-window-height`, and shortcut-inhibit.
3. **Hyprland 0.57 removed hyprlang.** `.conf` files are no longer read at all; the config must
   be Lua (`hl.*`) and the Home Manager module must use `configType = "lua"`. Use
   `Hyprland --verify-config -c <generated hyprland.lua>` for validation.
4. **Keep `configType = "lua"` explicit.** Home Manager's default is state-version dependent;
   `modules/hyprland/default.nix` pins lua so the format cannot silently change.
5. **Do not enable nixpkgs `programs.hyprlock`** — it force-enables the nixpkgs `hypridle`
   service. `security.pam.services.hyprlock.text = "auth include login"` is set by hand instead.
6. **`waybar`'s workspace module is chosen from `osConfig.system.compositor`**, and the battery
   module is laptop-only. waybar binaries are wrappers — grep `bin/.waybar-wrapped`, not `bin/waybar`.
7. **`awww-randomize` lives in `modules/desktop/`** (it was in the hyprland module while niri
   used it). It needs `wallpaperDir` to contain images: an empty dir used to spin at 100% CPU,
   now it sleeps `INTERVAL` between attempts.
8. **Only `hosts/desktop/oddities.nix` blacklists i915** (`module_blacklist=i915`).
   `nixos-hardware`'s `common-gpu-intel-disable` used `lib.mkDefault`, lost to the plain defs,
   and contributed nothing — its import was dropped. Adding it back does not disable the iGPU.
9. **Dead by design, not by accident**: `hosts/desktop/virt.nix` (VFIO) is kept but imported
   from nowhere — `# ./virt.nix` in `hosts/desktop/hardware-configuration.nix` is commented.
   Do not delete it; see the nixpkgs-bump section of `TODO.md`.
10. **`/etc/nixos/configuration.nix` is a stale 2023 copy.** Do not edit it; the flake is the
    source of truth.
11. `system.stateVersion = "23.05"` in `modules/system/configuration.nix` while the running
    system is 26.11 — leave stateVersion alone unless doing an explicit migration.
12. **`nix build .#nixosConfigurations.<host>` fails** with `error: 'nixosConfigurations.laptop.type' is
    not a string but a set`. Use `nixos-rebuild dry-build --flake .#<host>`, or
    `nix build --impure --expr '...(getFlake (toString ./.)).nixosConfigurations.<host>.config.system.build.toplevel'`.
13. **waybar is started by systemd, not by `desktop.sessionCommands`.**
    `programs.waybar.systemd.enable` makes `waybar.service` `WantedBy=graphical-session.target`, which
    both niri and hyprland reach. Listing `[ "waybar" ]` in `sessionCommands` as well starts a second
    instance at login (two overlapping bars); `pgrep -af waybar` showed both. dunst is the mirror case:
    its unit is D-Bus activated only, so it *does* need the `sessionCommands` entry.

## Branches

- `main` — the default branch on GitHub, so a fresh clone starts here. Fast-forwarded to
  `niri` (`b53820a`); keep it that way rather than merging sideways into it.
- `niri` — integration branch, build here; same commit as `main` today.
- Deleted: `desktop`, `desktop-wip`, `vimtex`, `compositor-selection`. They were all ancestors
  of `niri`, and `desktop*` predated the niri rewrite (nvidia, steam, `config.desktop.enable`
  are on `niri` now). Do not resurrect a branch per device — that pattern is what rotted for a
  year; see Track 1 in `TODO.md`.

## Automated nixpkgs bump (`.github/workflows/nixpkgs-bump.yml`)

Weekly (Sun 04:00 UTC) or manual `workflow_dispatch`. Never merges; you do.

1. `update`: `nix flake update` (every input) on `niri`, opens/refreshes PR `bump/nixpkgs` →
   `niri` (label `nixpkgs-bump`) with a per-input before/after/compare table. A PR opens whenever
   `flake.lock` changes at all. Skips if `bump/nixpkgs` already carries fix commits, so an
   unreviewed fix is never force-reset. `adthand` pins a `cargoHash`, so its bumps may need a new hash.
2. `build` (matrix laptop/desktop): `nothing-but-nix` frees ~100 GB for `/nix`, then flake check,
   full `system.build.toplevel`, and `niri validate` / `Hyprland --verify-config`.
3. `report`: one PR comment per run — **Safe to merge** or **Changes needed** — with a
   before/after version table (nixos, kernel, mesa, nvidia, niri, waybar) and the failing log tail;
   labels `safe-to-merge` / `needs-changes`.
4. `fix` (failure only): `claude-code-action` diagnoses from the logs under AGENTS.md rules, the
   workflow commits its diff to the PR branch, comments the summary + diff, then dispatches itself
   with `verify=true` to rebuild once. A failing verify run says "needs a human" and stops.

Setup: Settings → Actions → General → "Allow GitHub Actions to create and approve pull
requests", and a `CLAUDE_CODE_OAUTH_TOKEN` secret (`claude setup-token`). Schedules only run
from the default branch, so the workflow must be on `main`.

## Verification checklist before proposing a change

```bash
nix flake check --no-build
nix build --no-link --print-out-paths --impure --expr 'let f = builtins.getFlake (toString ./.); in
  f.nixosConfigurations.desktop.config.home-manager.users.nasir.programs.niri.finalConfigFile' \
  | xargs -r niri validate -c
```

`.githooks/pre-push` runs the first line on every push (`git push --no-verify` to bypass).

Assertions are the fastest way to prove compositor wiring is coherent — deliberately break a
host (`--impure --expr` with `extendModules` + `mkForce`) and check the error message names the
real problem before trusting the happy path.

Rendering bugs are invisible here: `nix flake check` and `niri validate` only prove the config
parses, not that an output name or lid switch exists on that machine.
