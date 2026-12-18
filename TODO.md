# TODO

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

## Flake maintenance

- [ ] Retarget `BASE` in `.github/workflows/nixpkgs-bump.yml` from the retired `niri` branch
      to `main`. Run it manually to verify checkout; when inputs change, confirm the PR
      targets `main` and both host builds report results.

## Desktop smoke tests

- [ ] Test suspend/resume, hyprlock unlock without a fingerprint prompt, wallpaper rotation,
      audio, and brightness controls on the running Niri desktop.
- [ ] Live-test the alternate Hyprland session: groups, master-layout resizing, screenshots,
      DPMS, and media keys. Reassess whether to keep Hyprland now that both hosts default to Niri.

## Deferred: desktop VFIO

- [ ] If GPU passthrough is needed, check `hosts/desktop/virt.nix` against the current kernel,
      libvirt, and OVMF. Plan how to recover the host display before binding its only active
      GPU to VFIO. Leave the module unimported until then.
