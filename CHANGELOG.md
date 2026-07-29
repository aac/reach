# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/).

## [Unreleased]

## [0.6.0] - 2026-07-22

### Added
- **Sender-identity wire pin (opt-in).** `references/wire.md` gains a "Sender identity" section: a registry MAY declare one short **sender label** naming the machine/instance it belongs to, conventionally in `environment.md` under a `## Sender identity` section. When set, the agent prefixes the label onto the composed `message` (e.g. `[laptop]` and a space) for channels whose transport doesn't itself convey which machine sent — a shared account every machine sends as (iMessage on one Apple ID, a shared mailbox). Channels that already identify the sender skip it (a per-machine push app token, a distinct bot account, a local-desktop notifier read at the machine itself). **Unset = exactly current behavior** — no label, no transform, byte-for-byte unchanged sends; no hostname is auto-derived. The label is message content, **not a fourth substitution token** — the pinned surface stays `{message}`, `{payload}`, `{recipient}`, and channel files need no change.
- `examples/environment.md` — a reference environment file (the first shipped example of this registry element), showing the discovered-channels record and an optional `## Sender identity` label.

### Changed
- SKILL.md §5 (wire summary), §9 (environment file creation), §10 step 6 (send flow), and §12 (examples) carry the opt-in sender label.
- `references/setup-workflow.md` (environment file creation) and `references/pattern.md` (the "Environment file" term) note the optional sender label; setup records *which* channels carry it at setup time, since the send-time agent can't rediscover how the accounts are wired.
- Motivated by a live case (2026-07-22): two machines both texting the owner via iMessage produced two unlabeled threads with no way to tell which machine sent. Both local registries had already grown a hand-written `## Sender identity` section as a prototype; this lands the generic mechanism. (act-1a2a73)

## [0.5.0] - 2026-07-20

### Added
- **Content-limit wire pin.** `references/wire.md` gains a "Content limits" section: a channel file's `## Capabilities` declares three things a sending agent can't discover at send time — the **ceiling** (how much content arrives intact, and what happens past it), the **click-through** (whether the delivered thing opens anything, and *what*), and **durability** (retrievable later, or transient). The agent checks them at channel-*selection* time, alongside credential-tier resolution: over-ceiling content selects a different channel or splits. Handing over-ceiling content to a channel that truncates silently is not acceptable — the recipient gets a cut-off message with no route to the rest while the delivery log records a success. An undeclared ceiling is **unknown, not unlimited**.
- **Ping-and-pointer pin.** Companion `wire.md` section for channels that can only carry a short or transient notice: a short **ping** under the ceiling saying what happened and where the rest is, plus a durable **pointer** (file path, URL, or a message on a channel that holds content) written *before* the ping and named in it. Pinned: the pointer resolves without the ping, the pointer exists first, and the ping names it in a form the recipient can act on from the notice alone. A click-through that lands somewhere unrelated is worse than none.
- **Carrying channel beats the split.** The split is pinned as the *fallback*: if a tested channel can carry the whole content, holds it durably, and alerts the recipient on its own (a chat thread such as iMessage typically does all three), the agent sends the whole content there and skips the ping entirely. A notice on one channel pointing at a message on another is two sends doing a job one channel could do.
- `examples/channel-ping-pointer.md` — a third reference channel file, illustrating the limited-channel dimension (hard ceiling, dead-end click-through, no durability) the way the existing two illustrate the credential modes.

### Changed
- SKILL.md §5 (wire summary), §6 (channel shape), §10 step 4 (send flow), and §12 (examples) carry the content-limit check and the ping + pointer split.
- `references/setup-workflow.md`: step 3 records limits in `## Capabilities`; step 4's test send is where they get **measured** — send something long enough to find the ceiling, click the delivered thing and confirm where it lands, note whether it's still retrievable a minute later.
- Motivated by a live incident (2026-07-18): an unattended agent routed a long summary to a desktop-notification channel that truncated it silently, and its click-through opened the scripting host rather than the content. Both facts were discoverable at setup and neither was written down, so every agent rediscovered them the hard way — or didn't.

## [0.4.1] - 2026-07-19

### Changed
- **Skill reduction (−39% always-on body; −31% across all files).** `SKILL.md` cut from 4,419 to 2,713 words, with references and examples trimmed on their own merits — no behavior change intended or observed. The reduction was produced by an independent blind reducer and certified against released v0.4.0 by a frozen eval (30 candidate runs across 6 evals; every gateable assertion matched the source baseline, with a working deliberately-broken control proving the eval can fail). Every command, flag, wire format, and pinned path is preserved verbatim. Dogfooded live since 2026-07-16 with no regressions.
- `.claude-plugin/marketplace.json` version re-synced (was left at 0.3.1 by the 0.4.0 release).

## [0.4.0] - 2026-07-11

### Added
- **Delivery log wire pin.** `references/wire.md` gains a "Delivery log" section pinning an append-only JSON Lines file at `~/.reach/delivery-log.jsonl` (beside `preferences.md`/`environment.md`/`credentials`): one record per send attempt, **metadata only** (no message bodies, no payload contents, no credentials — ever), best-effort (a failed log write never fails a send; skipped on read-only sandboxes). The record field set — timestamp, channel, recipient slug, outcome (`sent`|`failed`|`skipped`), error class, message id/content hash — is advisory like the preferences frontmatter; the location, append-only discipline, and metadata-only rule are what's pinned. Nothing leaves the machine — local file only, no telemetry.
- SKILL.md §5 (wire summary), §10 (invocation failure) now name the pinned path so a fresh agent can actually find the log the "did it get through?" promise points at; §14 (out of scope) reworded to distinguish read receipts (recipient-side, still out of scope) from the attempt log (agent-side, now in scope).

### Changed
- Reopens and **resolves** the delivery-log scope decision that `brief-v3.md` bundled under "Delivery confirmation / audit log" and scoped out. The bundle conflated two things: read receipts (rightly out of scope) and an attempt log (a genuine cross-session doc gap — SKILL.md §10 already assumed a log location without pinning one). Motivated by public feedback on the 2026-07-10 LinkedIn announcement: "A missed push is hard to debug without a small delivery log." (act-c1b42e)

## [0.3.1] - 2026-07-07

### Changed
- `examples/channel-ambient-auth.md`: corrected the iMessage attachments note — iMessage carries files and AppleScript can express a file send (`send POSIX file …`), though reliability varies by macOS version; the reference stays text + payload.
- Resolved README/AGENTS/CONTRIBUTING review annotations: fixed the reference-doc count (six, not nine), trimmed the Codex install note to the action, collapsed the `install.sh` section to a one-line pointer matching the sibling tools, and scoped "Codex safety notes" to genuinely Codex-sandbox consequences (general reach security rules now point to `references/security.md`). Softened the `docs/`-directory pointers, which named a directory not shipped in the public tree.

## [0.3.0] - 2026-07-05

### Removed
- `references/environment.md` and `references/channel-shape.md` — cut per the measured reference-eval A/B in skill-minimizer's `docs/pilot/reference-eval-ab-result.md` (act-208131). Both were the clean cut-candidates: removing each was behavior-neutral (RX1, N=3) because the environment-file setup/recall concern lives canonically in SKILL.md §9–§10, and the channel-file five-section shape is pinned in `references/wire.md` and shown inline in SKILL.md §6 plus the two `examples/` channel files. The runtime `~/.reach/environment.md` file the skill writes is unaffected — only the redundant reference doc was removed.

### Changed
- Trimmed `references/security.md`, `references/preferences.md`, and `references/recipient-descriptors.md` to their single-home content, per the same A/B. The measured-redundant slices were removed and their canonical copies kept in the skill body / `references/wire.md` / `references/pattern.md`: the prefs-edit diff-quote and injection-aware-override norms (`security.md`, → SKILL.md §11/§13 + `pattern.md`); the `quiet_hours` deep-dive and the prose-wins conflict rule (`preferences.md`, → `wire.md` + SKILL.md §8); the promotion path (`recipient-descriptors.md`, → SKILL.md §7 + `examples/recipient-individual.md`). Unmeasured/unique content (provenance, credential hygiene, partial-delivery, the larger prefs example, delivery modes, lifecycle) is untouched.
- SKILL.md §6, `references/setup-workflow.md`, and README.md: repointed the mentions of the removed `channel-shape.md` and `references/environment.md` to their canonical homes (`wire.md`, SKILL.md §6/§9/§10). No body content was otherwise rewritten.

## [0.2.1] - 2026-06-13

First public release. Supersedes the internal `0.1.0` bundle with a recipient-aware
registry model and public-project packaging.

### Added

- **Recipients as a first-class concept.** Recipient descriptors (`recipients/`) model
  who a payload is going to, separately from the channel it travels over. Individual and
  team recipients, with direct, fan-out, and shared-channel delivery modes
  (`references/recipient-descriptors.md`, plus individual and team examples).
- **Environment file.** A per-user environment reference splitting setup-time
  discovery from execution-time recall, including preflight and classifier interaction
  (`references/environment.md`).
- **Per-recipient preferences.** Preferences can be scoped per-recipient as well as
  global, with documented conflict resolution between the two
  (`references/preferences.md`).
- **Generic API channels.** A channel may be an arbitrary API call; a device is modeled
  as a channel handle on a human or team recipient rather than a recipient itself.
- Public-project boilerplate: `SECURITY.md`, `CONTRIBUTING.md`, and GitHub issue templates.
- GitHub Actions CI workflow, including a version-lockstep check across the Claude and
  Codex plugin manifests.
- `install.sh` CLI-only fallback install path.
- Codex plugin manifest (`.codex-plugin/plugin.json`).

### Changed

- **Registry layout.** The single `adapters/` directory is replaced by a `channels/` +
  `recipients/` split, so the registry survives project hops while distinguishing the
  channel from who it reaches.
- **Terminology.** "Adapter" is renamed to "channel" throughout the skill, references, and
  examples; the reference examples are renamed accordingly
  (`channel-ambient-auth.md`, `channel-credential-store.md`).
- **Wire contract.** Updated substitution surface — the payload token is `{payload}`
  (replacing the v0 `{url}` token).
- **License** switched to Apache 2.0 (was an inconsistent MIT/Apache mix).
- Personal Claude config (settings, `CLAUDE.md`) is no longer shipped to public clones.

### Removed

- The `adapters/` layout is superseded by the channels + recipients model. The earlier
  bundle is preserved in git history.

## [0.1.0] - 2026-05-23

### Added

- Skill entry point (`skills/reach/SKILL.md`) with pattern summary, wire pins, setup workflow, send-flow spine, and security must-fix list.
- Six reference documents: pattern invariants, wire specification, adapter shape, preferences substrate, setup workflow, and security considerations.
- Two example adapters illustrating credential modes: ambient-auth (iMessage via osascript) and credential-store (Pushover).
- Claude Code plugin manifest (`.claude-plugin/plugin.json`).
- Codex plugin manifest (`.codex-plugin/plugin.json`).
- Runtime registry specification (`~/.reach/` with adapters, preferences, and credentials).
