# reach

`reach` is a pattern + skill that lets an agent page the user through whatever channels the user has set up — SMS, email, push, chat, anything — guided by preferences the user controls. Agents pick a channel (or several) and invoke via a standard channel-file shape; credentials stay out of agent context to the fullest extent possible.

reach ships only the skill bundle: `SKILL.md`, six reference documents, and five examples (three reference channel files illustrating the credential modes and the limited-channel ping+pointer case, two reference recipient descriptors illustrating the recipient shapes). There is no binary, no CLI, no MCP server.

reach is in daily use and pre-v1: the on-disk format and skill content can still change between versions. The skill bundle is complete; the runtime registry is created by setup conversations on each machine.

## Install

Installing the plugin is the canonical path. The repo is packaged for **Claude Code** and **Codex** — the same harness-neutral skill bundle under `skills/reach/` loads on either; only the packaging wrapper differs.

Cowork, the Claude Desktop app, and claude.ai aren't supported hosts yet — a planned addition, not a requirement for anything below.

### Claude Code — plugin marketplace

Add this repo as a marketplace, then install the plugin. The skill auto-loads from `skills/reach/`.

```sh
/plugin marketplace add aac/reach
/plugin install reach@reach
```

### Codex

Point Codex at this repo and let it install, or symlink the skill directly:

```sh
git clone https://github.com/aac/reach
ln -s "$PWD/reach/skills/reach" ~/.codex/skills/reach
```

### CLI / offline fallback

No plugin manager? Point your agent at this repo and let it install whatever way fits — the skill bundle is harness-neutral under `skills/reach/`. There's also an idempotent `install.sh` that clones the repo and sets up the skills-dir symlink (run `./install.sh --help` for options).

**Codex safety notes for reach.** The runtime registry at `~/.reach/` lives outside the workspace, which makes Codex sandbox boundaries visible at every write. The consequences specific to Codex's sandbox-and-approval model:

- **Channel, recipient, preferences, and credential writes may require approval.** `~/.reach/channels/`, `~/.reach/recipients/`, `~/.reach/preferences.md`, and `~/.reach/credentials` are all outside any workspace sandbox; expect explicit approval prompts during setup.
- **Outbound sends may require network or credential-bearing shell.** Channels whose call shape invokes `curl`, `osascript`, or similar are subject to Codex command approval policy. Surface the command shape to the user before first send on a new channel.

reach's other security rules — credential writes confirming storage location, in-session overrides coming only from real user turns, preference edits quoting the diff first, and unknown-provenance channel files being surfaced before use — aren't Codex-specific; they hold on every harness. See [`references/security.md`](skills/reach/references/security.md).

## Runtime registry

Reach reads and writes a per-user on-disk registry, independent of the skill bundle:

```
~/.reach/
├── channels/           # one file per channel — instruction-shaped, agent-readable
├── recipients/         # one file per recipient — who to reach and how
├── preferences.md      # prose document of how the user wants to be reached
├── environment.md      # discovered tools and credential locations (written at setup time)
└── credentials         # fallback credential store (only when ambient auth / env vars don't apply)
```

Setup conversations (an agent helping the user add a new channel) populate this directory. The bundle itself ships nothing here.

## What's in this repo

The skill bundle under `skills/reach/`:

| Path | Purpose |
|---|---|
| `skills/reach/SKILL.md` | Entry point — when to use reach, the pattern at a glance, choice surfaces, pointers into the references. |
| `skills/reach/references/pattern.md` | The six invariant pattern properties any implementation must preserve. |
| `skills/reach/references/wire.md` | The fixed contract two independent agents must share to interoperate — channel path, recipient path, payload contract, credential resolution, atomic writes. |
| `skills/reach/references/recipient-descriptors.md` | Recipient descriptor shape, lifecycle, delivery modes (direct, fan-out, shared-channel), and provenance discipline. |
| `skills/reach/references/preferences.md` | The prose preferences substrate — frontmatter fields, conflict resolution, per-recipient vs. global. |
| `skills/reach/references/setup-workflow.md` | Interactive channel setup, recipient creation, and environment file. |
| `skills/reach/references/security.md` | Security stance, trust position, the must-fix list, named-but-deferred items. |
| `skills/reach/examples/channel-ambient-auth.md` | Reference channel file illustrating the ambient-auth credential mode (an already-authed CLI / environment). |
| `skills/reach/examples/channel-credential-store.md` | Reference channel file illustrating the reach-managed credential-store fallback mode. |
| `skills/reach/examples/channel-ping-pointer.md` | Reference channel file illustrating a limited channel — hard content ceiling, unhelpful click-through, no durability — and the ping + pointer split. |
| `skills/reach/examples/recipient-individual.md` | Reference recipient descriptor — ephemeral individual, minted in-session for a one-off send. |
| `skills/reach/examples/recipient-team.md` | Reference recipient descriptor — team recipient with fan-out and shared-channel delivery modes. |

Supporting files: `AGENTS.md` (design principles and orientation for anyone working on reach itself), `CONTRIBUTING.md` (how to propose changes), `.claude-plugin/plugin.json` (Claude plugin manifest), `.codex-plugin/plugin.json` (Codex plugin manifest, which keeps its `version` in lockstep with the Claude manifest).

## Privacy / telemetry: none

Reach ships no network code and collects no telemetry. All outbound communication happens through user-configured channels — reach itself never phones home, tracks usage, or makes network requests.

## License

Licensed under the Apache License, Version 2.0. See [LICENSE](LICENSE) for details.
