# AGENTS.md

Personal NixOS + Home Manager flake for two machines:

- `laptop` — Framework 12th-gen Intel, 2x scale on eDP-1
- `desktop` — Intel iGPU disabled + NVIDIA RTX 4070 SUPER, DP-1 + HDMI-A-1

Everything user-facing is Home Manager; NixOS config is only hardware/services/security.
Both hosts default to Niri. Hyprland is an alternate per-host choice.

## Quick commands

```bash
nix flake check --no-build                      # eval both hosts (fast gate)
nixos-rebuild dry-build --flake .#laptop         # eval + resolve the closure
nixos-rebuild switch --flake .#laptop            # apply locally
nixos-rebuild build --flake .#desktop            # build the other host here first
```

Each host is switched **on that host** (`git pull` + `nixos-rebuild switch --flake .#<host>`).
Keep a previous bootable generation for rollback. There is no remote activation: `desktop`
has no DNS entry, and remote builds are off.

Don't delete `/etc/nix` when cleaning up `/etc/nixos`: it enables `nix-command flakes`.
A flake switch restores it; `NIX_CONFIG='experimental-features = nix-command flakes' nix …`
is a temporary workaround for bare `nix` commands.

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
modules/pi/               pi coding agent: mcp-nixos MCP server, npm extensions/, claude+herdr,
                          pi-claude-code (git-pinned Claude subscription provider),
                          pstack (input `ppstack`; its statechart Lean/TLC paths go in sessionVariables)
modules/pi-voice/         pi-voice dictation (desktop only): own npm project in extension/, model pinned
modules/feynman/          feynman research agent (input fused from github:stdcout1/feynman);
                          programs.feynman.enable + preview (pandoc)
modules/waybar/, modules/scripts/, modules/xdg/, modules/theming/, ...
.githooks/pre-push        nix flake check --no-build (enable: core.hooksPath=.githooks)
```

Conventions:

- A module exposes exactly `options.modules.<name>.enable = mkEnableOption "<name>";`.
- Host differences belong in `hosts/<host>/*`, not in `if hostname == "..."` inside shared modules.
- New module → add `./name` to `modules/default.nix`, then enable it in the host `user.nix`.
- Use `programs.niri.settings` (typed/validated), not `programs.niri.config` raw KDL.
- **pi npm extensions are one npm project.** `modules/pi/extensions/package.json` pins every
  extension; `modules/pi/default.nix` passes each `node_modules/<pkg>` **directory** through
  `programs.pi.coding-agent.extensions` (→ repeated `--extension`). Passing the directory (not
  `dist/index.js`) matters: `package-manager.ts:resolveLocalExtensionSource` treats a directory
  as a package and `collectPackageResources` folds in the `pi` manifest's `skills`/`prompts`, so
  the bundled 3 skills and 6 prompts load. A single file loads that one extension only
  (verified on pi-subagents 0.90: dir = 33 extension cmds + 6 prompts + 4 skills,
  `bundle/index.js` = 21 + 0 + 0; 0.91 dropped its bundled `pi-subagents` skill).
  Bump versions → `npm install --package-lock-only --ignore-scripts --legacy-peer-deps` →
  recompute `npmDepsHash`. `--legacy-peer-deps` is required because `@earendil-works/pi-*`,
  `typebox`, `jsdom` and `mermaid` are peer deps that pi itself provides; installing copies
  would shadow pi's module mapping. `npmRebuildFlags = [ "--ignore-scripts" ]` keeps
  `better-sqlite3` and `pi-advisor-flow`'s bun preinstall check out of the sandbox.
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
The spelling `adthand-dameon` in `modules/desktop/default.nix` matches the upstream binary.

### Hyprland keybind mapping

Read `modules/niri/default.nix` and `modules/hyprland/hyprland.lua` side by side when editing binds.
Hyprland has no column model, so several chords use groups or master-layout actions instead.

| Chord | Niri | Hyprland |
|---|---|---|
| `Mod+1..9` / `Mod+Ctrl+1..9` | Focus / move window to workspace 2..10 | Same; also move with `Mod+Shift+1..9`. `Mod+0` / `Mod+Shift+0` focus / move to workspace 11 |
| `Mod+Space` | Toggle tabbed column | `hl.dsp.group.toggle()` |
| `Mod+Comma` / `Mod+Period` | Consume / expel window | `hl.dsp.window.move({ into_group = "left" })` / `{ out_of_group = true }` |
| `Mod+Tab` / `Mod+Shift+Tab` | Focus next / previous window or column | `hl.dsp.group.next()` / `hl.dsp.group.prev()` |
| `Mod+R` | Cycle preset width | `hl.dsp.layout("orientationcycle left top right bottom")` |
| `Mod+Minus/Plus` | Change column width by 10% | `splitratio` on `Mod+Minus/Equal` |
| `Mod+Shift+Minus/Plus` | Change window height by 10% | `swapwithmaster` on `Mod+Shift+Minus/Equal` |
| `Mod+C` | Center column | `hl.dsp.window.center()` |
| `Mod+F` / `Mod+Shift+F` | Maximize column / fullscreen window | Maximize / fullscreen window with `hl.dsp.window.fullscreen(...)` |
| `Mod+O` | Overview | Scratchpad via `hl.dsp.workspace.toggle_special()` |
| `Mod+Home/End` | Focus first / last column; add `Ctrl` to move the column | `focusmaster` on `Mod+Home`; no `End` or `Ctrl` variants |
| `Print` / `Mod+Print` / `Mod+Shift+S` | Select area / window / screen screenshot | `screenshot copysave output` / `active` / `screen` |

Shortcut inhibit (`Mod+Shift+Escape`) and dynamic cast (`Mod+Insert`, `Mod+Shift+Insert`,
`Mod+Delete`) are unbound in the Hyprland config.

## Known traps (verified, do not "fix" blindly)

1. **Hyprland keybinds mirror Niri, not Hyprland defaults.** Update both configs together.
2. **Hyprland has no column model.** Preserve the deliberate substitutions in the
   [keybind mapping](#hyprland-keybind-mapping).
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
   Do not delete it; see [desktop VFIO](TODO.md#deferred-desktop-vfio).
10. **The flake, not `/etc/nixos/configuration.nix`, is the source of truth.** Some machines
    may still have the old copy; do not edit or rebuild from it.
11. `system.stateVersion = "23.05"` in `modules/system/configuration.nix` is not the installed
    NixOS release. Leave it alone unless doing an explicit migration.
12. **`nix build .#nixosConfigurations.<host>` fails** with `error: 'nixosConfigurations.laptop.type' is
    not a string but a set`. Use `nixos-rebuild dry-build --flake .#<host>`, or
    `nix build --impure --expr '...(getFlake (toString ./.)).nixosConfigurations.<host>.config.system.build.toplevel'`.
13. **waybar is started by systemd, not by `desktop.sessionCommands`.**
    `programs.waybar.systemd.enable` makes `waybar.service` `WantedBy=graphical-session.target`, which
    both niri and hyprland reach. Listing `[ "waybar" ]` in `sessionCommands` as well starts a second
    instance at login (two overlapping bars); `pgrep -af waybar` showed both. dunst is the mirror case:
    its unit is D-Bus activated only, so it *does* need the `sessionCommands` entry.

14. **A `pi install`ed copy of a nix-packaged extension breaks pi outright.** Pi dedupes packages
    by identity, and `npm:pi-subagents@0.90.0` vs
    `local:/nix/store/…/pi-subagents` are different identities → `Tool "subagent" conflicts
    with …` for every tool, and *nothing* loads (verified: 0 extensions, 0 prompts, 0 skills).
    The same holds with the store path supplied via `-e` instead of `settings.packages`.
    `~/.pi/agent/settings.json` must keep `packages: []`, and `~/.pi/agent/npm/node_modules`
    must not contain any of the six. pi.nix merges `settings` with a shallow
    `jq '.[0] * .[1]'`, so declaring `packages` there would clobber what `pi install` writes;
    that is why `modules/pi/default.nix` uses `extensions` (`-e` dirs) instead.
    Metadata differs from a real install — pi reports `origin=cli, scope=temporary` rather than
    `origin=package, scope=user` — which costs exactly two things: no per-package changelog
    notice, and `-ne`/`--no-extensions` does not switch them off (`resource-loader.ts` always
    merges `cliEnabledExtensions`; verified: settings-declared package drops to 0 extension
    commands under `-ne`, the `-e` layout keeps all 19 non-builtin ones). Resources are
    byte-identical otherwise.

15. **`pi-claude-code` is git-only and shipped as raw TypeScript.** Not on npm (the
    `pi-claude-code` package there is an unrelated TUI/theme project). It has no build step —
    pi loads `./src/index.ts` directly, resolving its `.ts` siblings and importing
    `@earendil-works/pi-ai` through pi's own mapping — so `modules/pi/pi-claude-code.nix` is a
    plain `fetchFromGitHub` + `cp -r src package.json`, no node_modules and no `buildNpmPackage`.
    `src/inert-mcp.mjs` must stay beside the sources: `claude-cli.ts:978` resolves it via
    `new URL("./inert-mcp.mjs", import.meta.url)`. Upstream has no tags, so the rev is HEAD of
    `main` and the version is `0.1.0-unstable-<date>`; bump rev + hash together.
    It needs `claude` on `PATH` at runtime (supplied by llm-agents' `claude-code`), and
    `/claude-code-status` reports "installed and logged in" only when Claude Code's own
    credentials exist — pi never reads or stores them.

16. **`open-design` MCP is stdio over ssh, not a URL.** `modules/pi/default.nix` declares the
    `open-design` entry (`ssh -T od-mcp`, `timeout = 300` because design runs are slow) and the
    `od-mcp` Host block via `programs.ssh.settings`. The server side is
    `services.open-design.mcp.authorizedKeys` (open-design `nix/module.nix`, used by the server's
    `apps/open-design.nix`): the `od-mcp` user's key is forced to `open-design mcp`, so `id` and
    port forwarding are refused. The private key `~/.ssh/od-mcp` and the `mc.nasirk.ca` line in
    `~/.ssh/known_hosts` are **not** managed by nix; copy both to a new machine by hand.
    `programs.ssh.enable` makes `~/.ssh/config` a store symlink, so a hand-written config must be
    moved aside before the first switch or Home Manager refuses to clobber it.

17. **feynman follows both `nixpkgs` and `llm-agents`.** `feynman.inputs.nixpkgs.follows = "nixpkgs"`
    builds it against our pin; `feynman.inputs.llm-agents.follows = "llm-agents"` reuses the
    `claude-code` already in the closure from `modules/pi` instead of a second build from
    feynman's own llm-agents pin (left unpinned it built a private `claude-code-2.1.341` and put
    a second `claude` on `PATH`). Upstream deliberately does not follow llm-agents' *nixpkgs*
    (only tested and cached at its own pin); we follow the llm-agents flake itself, which is
    what `modules/pi` already pins, so the `claude` binary is shared. Feynman's
    `claudeCode.enable` (default true, inherited from its HM module) points
    `PI_CLAUDE_CODE_COMMAND` at that driver's `bin/claude`, which the bundled
    `pi-claude-code` extension runs as its `claude-code/...` provider. Feynman saves that
    provider's default itself (`saveDefaultModelSpec`, after `claude auth status` names a
    signed-in account) because the extension's models only exist once Pi loads it: setup
    counts such a default as configured instead of re-prompting, and a non-interactive run
    starts with it. The extension is
    fetched in `nix/package.nix` at a pinned rev and copied into Feynman's
    `node_modules`, so Feynman names it with `--extension` on every launch; the old
    `claude-agent-sdk` preset and its `claude-bridge` provider are gone (`claude-bridge.json`
    and `~/.feynman/claude-code/claude` are dead files a machine may still carry).

18. **pi-voice is a separate npm project from `modules/pi/extensions`** so the laptop never
    builds its native code. It ships prebuilt binaries (`transcribe-cpp`'s
    `@transcribe-cpp/linux-x64-cpu-vulkan`, `@handy-computer/recorder`, `koffi`), which
    `autoPatchelfHook` links against libstdc++, `vulkan-loader` and `alsa-lib`. It is built from
    **pi's** nixpkgs (`inputs.pi.inputs.nixpkgs`), not ours: the `.node` files load into pi's
    `node`, whose glibc wins, so an `alsa-lib` from a newer nixpkgs failed with
    `GLIBC_2.43 not found` (verified at runtime; `ldd` from the shell passes and hides it). The musl koffi
    build and the non-Linux recorder prebuilds are deleted because nothing can satisfy them.
    There is no CUDA provider on npm: Vulkan is the GPU path (a smoke test found
    `Vulkan0 = RTX 4070`). The model is `parakeet-unified-en-0.6b` Q8_0, fetched by `fetchurl`
    at the catalog's pinned HF revision and sha256. An activation script writes
    `~/.pi/agent/pi-voice.json`, and on later switches only resets its `.model` so the user's
    `/voice-settings` choices survive. Picking another model in `/voice-settings` downloads it
    into `~/.cache/huggingface`, and the next switch points it back at the pinned one. Bump
    the version → regenerate the lock and `npmDepsHash`; if the catalog's revision or sha256
    changes, update both in `modules/pi-voice/default.nix`.

## Branches

`main` is the default and integration branch for both hosts. The `niri` integration branch
and the old device/compositor branches are retired. Keep host differences in `hosts/<host>/`,
not in long-lived branches.

## Automated nixpkgs bump (`.github/workflows/nixpkgs-bump.yml`)

Scheduled weekly (Sun 04:00 UTC) or manual `workflow_dispatch`. Never merges; you do.
The workflow still points `BASE` at the retired `niri` branch. See [flake maintenance](TODO.md#flake-maintenance)
before relying on new bump PRs.

1. `update`: `nix flake update` (every input) from `BASE`, opens/refreshes PR `bump/nixpkgs` →
   `BASE` (label `nixpkgs-bump`) with a per-input before/after/compare table. A PR opens whenever
   `flake.lock` changes at all. Skips if `bump/nixpkgs` already carries fix commits, so an
   unreviewed fix is never force-reset. `adthand` pins a `cargoHash`, so its bumps may need a new hash.
2. `build` (matrix laptop/desktop): `nothing-but-nix` frees ~100 GB for `/nix`, then flake check,
   full `system.build.toplevel`, and validation of each host's configured compositor.
3. `report`: one PR comment per run — **Safe to merge** or **Changes needed** — with a
   before/after version table (nixos, kernel, mesa, nvidia, niri, waybar) and the failing log tail;
   labels `safe-to-merge` / `needs-changes`.
4. `fix` (failure only): `claude-code-action` diagnoses from the logs under AGENTS.md rules, the
   workflow commits its diff to the PR branch, comments the summary + diff, then dispatches itself
   with `verify=true` to rebuild once. A failing verify run says "needs a human" and stops.

Setup: Settings → Actions → General → "Allow GitHub Actions to create and approve pull
requests", and a `CLAUDE_CODE_OAUTH_TOKEN` secret (`claude setup-token`). Schedules only run
from the default branch, so the workflow must be on `main`.

Keep niri-flake's nixpkgs pin independent: forcing it to follow root nixpkgs can miss its
binary cache. Review Niri/Mesa compatibility when the pins diverge. `pi` and `adthand`
also keep their own nixpkgs pins.

## Verification checklist before proposing a change

```bash
nix flake check --no-build
nix build --no-link --print-out-paths --impure --expr 'let f = builtins.getFlake (toString ./.); in
  f.nixosConfigurations.desktop.config.home-manager.users.nasir.programs.niri.finalConfigFile' \
  | xargs -r niri validate -c
```

Enable `.githooks/pre-push` with `git config core.hooksPath .githooks` to run the first line
on each push (`git push --no-verify` to bypass).

Assertions are the fastest way to prove compositor wiring is coherent — deliberately break a
host (`--impure --expr` with `extendModules` + `mkForce`) and check the error message names the
real problem before trusting the happy path.

Rendering bugs are invisible here: `nix flake check` and `niri validate` only prove the config
parses, not that an output name or lid switch exists on that machine.
