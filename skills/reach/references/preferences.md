# Preferences

`preferences.md` lives at the root of the per-user registry (default `~/.reach/preferences.md`). It is how the human tells the agent *how they want recipients to be reached*. The file is human-authored, human-editable, and read by the agent on every send.

The substrate is **prose with a thin structured header**. The header pins three cheap-to-pin dimensions the agent can rely on without re-reading prose every time it wants to know "is this quiet hours?". The prose covers everything else — project rules, content-type rules, named-channel exclusions, anything the human articulates a preference along. The vocabulary belongs to the human, not to reach.

## Canonical structure

```markdown
---
quiet_hours: "23:00-07:00 America/New_York"
blocker_channels: [imessage, pushover]
routine_channels: [email, pushover]
---

<free prose>
```

The frontmatter is YAML, fenced by `---` lines, at the top of the file. The prose follows the closing fence. Frontmatter is optional — a prefs file with **no frontmatter is valid**, and the agent runs entirely on prose judgment plus the conservative default for that case.

## Pinned frontmatter fields

These three field names are on the wire. The agent can rely on them by name. Anything else under the `---` fence is free-form — the agent treats it the same way it treats prose (hint, not enforced).

### `quiet_hours`

A single time range with a **required** IANA timezone, e.g. `quiet_hours: "23:00-07:00 America/New_York"`. Quiet hours suppress routine sends; blockers still go through, on the agent's "what counts as a blocker" judgment informed by prose. The timezone-required rule (and the setup-gap handling when a timezone is omitted) is pinned in `wire.md` and stated in SKILL.md §8; it is not restated here.

### `blocker_channels`

An ordered list of channel names. The agent uses these when the urgency reads as blocker.

```yaml
blocker_channels: [imessage, pushover]
```

Names are channel filename stems (e.g. `imessage` references `~/.reach/channels/imessage.md`). The list is ordered — the agent tries the first, then the second, and so on. If a listed channel is missing from `~/.reach/channels/`, the agent treats it as not-present in the list and proceeds with the next entry. If all listed channels are missing, the conservative default kicks in.

### `routine_channels`

Same shape as `blocker_channels`, used for routine sends.

```yaml
routine_channels: [email, pushover]
```

The split between blocker and routine is the only urgency taxonomy on the wire. Anything finer (project-scoped urgency, content-type urgency, time-of-day urgency) lives in prose.

## Per-recipient preferences

Per-recipient routing preferences live in the recipient descriptor's `## Preferences` section (`~/.reach/recipients/<id>.md`), not in the global preferences file. The global file governs user-level routing — defaults that apply across all recipients when no per-recipient preference overrides them. Recipient-level preferences govern per-recipient overrides.

The two compose at send-time:

1. The agent reads the global `preferences.md` for user-level routing rules.
2. The agent reads the target recipient's `## Preferences` section (if present).
3. Per-recipient preferences override global preferences where they conflict. A recipient whose descriptor says "always use email" overrides the global `blocker_channels` list for sends to that recipient.

Per-recipient preferences are free prose — same substrate as the prose body of global preferences. There are no pinned frontmatter fields in the recipient descriptor's `## Preferences` section; the structured frontmatter fields (`quiet_hours`, `blocker_channels`, `routine_channels`) live only in the global file.

This separation keeps the global file focused on the user's own routing preferences and avoids the file growing unboundedly as recipients accumulate. A user with thirty recipients doesn't need thirty sections in `preferences.md` — each recipient's routing lives with the recipient.

### What goes where

- **Global preferences:** the user's default urgency-to-channel mapping, quiet hours, project-specific routing, content-type rules, channel exclusions, meta-guidance to the agent. Anything that applies across recipients or governs how the user themselves wants to be reached.
- **Per-recipient preferences:** routing overrides specific to one recipient. Channel ordering for that person, quiet hours overrides ("don't text after 9pm their time"), preferred content format, anything that applies to sends directed at this recipient specifically.

When a send targets `self`, the global preferences are the only preferences that apply — the `self` recipient's `## Preferences` section is typically empty or absent, since the global file already captures the user's own routing wishes.

## Conflict resolution: prose wins

Frontmatter is *hints*, not rules: on any conflict between a frontmatter hint and a prose statement, **prose wins** — at the global level and, equivalently, when prose in a recipient descriptor's `## Preferences` section conflicts with the global frontmatter hints. The rule itself is pinned on the wire (`wire.md` §"Frontmatter vs prose conflict") and stated in SKILL.md §8; the only thing to add here is the mechanical note that the agent does *not* rewrite frontmatter to match prose — it leaves the frontmatter as the user wrote it and applies prose where it applies.

## Re-read on every send

The agent re-reads `preferences.md` fresh on every send. **No parsing-into-state caching across sends.** A user who edits the file mid-session has their edit picked up by the very next send, not on some next-session boundary. This invariant matters when the human is actively shaping the prefs in conversation.

The same freshness applies to per-recipient preferences — the agent re-reads the recipient descriptor on every send, not from a cached parse.

(In-session prompt-caching of recently-read tool output is fine and outside this contract; the invariant is that the agent issues a fresh read for every send.)

## Conservative default

Triggers when **both** frontmatter and prose are silent on the situation in autonomous mode — frontmatter has no applicable field (no `blocker_channels`/`routine_channels`, or the listed channels are all missing) and prose says nothing the agent can apply. Frontmatter hints that *do* apply (e.g. `quiet_hours`) still take precedence over the default.

When the trigger fires, the agent:
1. Sends via the lowest-friction tested channel — default order: email > push > SMS, but **only channels the user actually tested during setup** count.
2. Tags the message with a one-line suffix: `[reach: no preference applied — say if you'd like this routed differently]`.

This gives the user a feedback loop the next time they're in chat. The point is that silence is recoverable, not catastrophic.

Interactive sessions don't need the default — when prefs are silent, the agent can just ask. The default is for autonomous mode where there's no live user to consult.

## A larger illustrative `preferences.md`

This is one prefs file a user could plausibly write after a few weeks of dogfooding reach. It is not the only valid shape — the prose dimensions are whatever the human articulates them along.

```markdown
---
quiet_hours: "23:00-07:00 America/New_York"
blocker_channels: [imessage, pushover]
routine_channels: [email, pushover]
---

Default routing: email for anything routine — daily summaries, "deploy
finished," weekly digests. SMS-class channels (imessage) only for blockers:
production down, security alerts, a build break that gates the morning's
work, anything that needs my decision in the next hour.

## Project-specific

- **orchestrate**: only page me about completed runs (success or fail).
  In-flight task failures inside a run are noise — skip them unless they
  block the whole run from finishing.
- **reach** (this repo): page on PR-ready or any blocker; silent on
  routine task completions, I'll see them in the act log.
- **work-things**: never use personal imessage. Email only — including for
  blockers. If email is down, fall back to pushover, but never SMS.
- **side-project-x**: I'm not actively working on this. Batch updates to a
  single weekly email digest on Friday morning. No mid-week pages unless
  the production deploy is failing.

## Content-type rules

- Financial alerts (Stripe, bank, anything money-shaped): always blocker,
  even at 3am. Use imessage.
- "Your scheduled job ran" notifications: never page. Log it, I'll check
  in the morning.
- Build failures on `main`: blocker. Build failures on feature branches:
  routine, email.

## Time-of-day overrides

Quiet hours above are firm — don't page between 23:00 and 07:00 local
unless it's a real blocker (production, financial, security). Even then,
prefer pushover over imessage at night — pushover's silent-by-default,
imessage rings.

Weekends: treat as quiet hours for anything work-shaped. Personal stuff
(family iMessages, calendar reminders) is fine.

## Channel exclusions

- **Never use discord.** I don't check it. If you somehow have a discord
  channel, ignore it.
- **Slack only for work-things projects.** My personal projects don't use
  slack and I won't see it there.

## Notes to the agent

If you're unsure whether something is a blocker, default to routine.
Over-paging is worse than under-paging — I'd rather catch a delayed
email than learn that my phone has been buzzing about non-blockers
all afternoon. If routine sends are starting to feel noisy, ask me to
tighten the rules; don't just stop sending them silently.
```

The frontmatter pins quiet hours and per-urgency channel lists. The prose extends with project rules, content-type rules, time-of-day exceptions, channel exclusions, and meta-guidance to the agent. None of that prose structure is normative — another user's prefs might be a single paragraph, or organized by season, or grouped by recipient. The shape is the human's.

## What's *not* on the wire

For clarity on what an agent reading this file is *not* obliged to find:

- No standardized urgency taxonomy beyond `blocker` vs `routine`. "Critical," "noise," "FYI," "ping" — all valid prose vocabulary, none of it pinned.
- No prefs DSL or rules engine. Prose is interpreted by the agent in context, not parsed against a schema.
- No standard section names in the prose. The example above uses `## Project-specific`, `## Content-type rules`, etc. — those are illustrative organizing devices, not pinned headers.
- No required field ordering in the frontmatter. `quiet_hours` can come last; field order is not on the wire.
- No prefs file format beyond "markdown with YAML frontmatter." No `.json`, no `.toml` variant pinned.
- No per-recipient preferences in the global file. Per-recipient routing lives in recipient descriptors (`~/.reach/recipients/<id>.md`), not here.

If a fresh agent finds prose dimensions the user articulates that don't match any of the above shapes, the agent applies them. The substrate is prose; the agent is the interpreter.
