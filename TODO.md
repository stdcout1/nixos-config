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
- [ ] Decide whether Pi-native jobs also need tree rows. If so, opt in with
      `options: { machine: "local", context: "fresh" }` and `cwd` set to an existing
      worktree. Point `PI_SUBAGENT_PI_BINARY` at the same wrapped `pi` and verify the
      child starts and returns its result. [Core placement](https://github.com/nicobailon/pi-subagents/pull/3352)
      cannot fork the parent chat or allocate a Pi-managed worktree (`worktree: true`).

## Deferred: billion-context for Claude Code

Waiting on [pi-claude-code #70](https://github.com/earendil-works/pi-claude-code/pull/70).
pi-claude-code's turn relay sends Claude Code's requests with `node:https`, so inline bili never
sees them and Pi's own compaction handles Opus. bili refuses compaction ownership for the
`process://claude-code` base URL unless the provider is in `BILI_NON_HTTP_PROVIDERS`.

Tested 2026-12-22 (Pi 1.10, bili 0.1.219, claude-code 2.1.354, #70 at `5f668a3`) against a
standalone `bili start --port 8787` with `BILI_PI_INLINE=0`,
`BILLION_CONTEXT_ATTACH=http://127.0.0.1:8787`,
`PI_CLAUDE_CODE_UPSTREAM_URL=http://127.0.0.1:8787/bili/https://api.anthropic.com` and
`BILI_NON_HTTP_PROVIDERS=claude-code`:

- Every Opus request reached bili under Pi's own session id, so #70's metadata headers work.
- A manual `compress` saved ~7.2K tokens; the next request dropped from 35.6K to 22.9K input
  tokens and Opus still answered from the folded summary.
- Pi's threshold compaction started and bili cancelled it (`compaction_end aborted`); with
  `compress.nudgeGrowthTokens` lowered to 8000, Opus called `compress` itself (55.3K → 24.8K).
  The default step is 50000, and the prompt invited tool use, so that is a mechanism check only.
- #70's fallback catalog routes Pi's `claude-opus-5-5` as `opus[1m]`, which Claude Code 2.1.354
  resolves to `claude-opus-5-6`: bili logged 5.6 while Pi recorded 5.5. Recheck after merge.
- Inline bili serves only `/__bili/` on its random port, so the relay needs a standalone proxy.

- [ ] Once #70 merges: bump `modules/pi/pi-claude-code.nix`, run bili as a `systemd --user`
      service on `127.0.0.1:8787` from the extensions package with auto-update off, and set the
      four variables above on the pi wrapper. Add a known trap to AGENTS.md: with ownership
      handed to bili, Pi stops compacting `claude-code` models, so a dead proxy means failed
      Opus requests and nothing compacts. Re-run the fold check and confirm the routed model id.
      If [billion-context #7542](https://github.com/ranxianglei/billion-context/pull/7542) has
      landed, drop `BILI_NON_HTTP_PROVIDERS`.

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
