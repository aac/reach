# Preferences

`preferences.md` lives at the registry root (default `~/.reach/preferences.md`). It tells the agent *how the human wants recipients reached* — human-authored and -editable, read on every send.

The substrate is **prose with a thin structured header**: the header pins three cheap-to-pin dimensions; the prose covers everything else — project rules, content-type rules, channel exclusions, whatever the human articulates. The vocabulary belongs to the human.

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

Three field names are on the wire; the agent relies on them by name. Anything else under the `---` fence is free-form (hint, not enforced).

- **`quiet_hours`** — a single time range with a **required** IANA timezone, e.g. `"23:00-07:00 America/New_York"`. Suppresses routine sends; blockers still go through on the agent's judgment. Timezone-required and setup-gap handling pinned in `wire.md` / SKILL.md §8.
- **`blocker_channels`** — an ordered list of channel filename stems (e.g. `[imessage, pushover]`), tried in order, for blocker-class urgency. A missing channel is skipped to the next; all missing -> conservative default.
- **`routine_channels`** — same shape (e.g. `[email, pushover]`), for routine sends.

Blocker-vs-routine is the only urgency taxonomy on the wire; anything finer lives in prose.

## Per-recipient preferences

Per-recipient routing lives in the recipient descriptor's `## Preferences` section (`~/.reach/recipients/<id>.md`), not the global file. They compose at send-time: the agent reads global `preferences.md` for user-level rules, reads the target recipient's `## Preferences` (if present), and per-recipient preferences override global where they conflict (a recipient descriptor's "always use email" overrides the global `blocker_channels` for sends to that recipient).

Per-recipient preferences are free prose — no pinned frontmatter fields; the structured fields (`quiet_hours`, `blocker_channels`, `routine_channels`) live only in the global file. The separation keeps the global file focused and bounded as recipients accumulate. When a send targets `self`, only global preferences apply — `self`'s `## Preferences` is typically empty.

## Conflict resolution: prose wins

On any conflict between a frontmatter hint and a prose statement, **prose wins** — globally and when a recipient descriptor's prose conflicts with global frontmatter. The rule is pinned in `wire.md` §"Frontmatter vs prose conflict" and SKILL.md §8; the mechanical note: the agent does *not* rewrite frontmatter to match prose — it leaves the frontmatter as written and applies prose where it applies.

## Re-read on every send

The agent re-reads `preferences.md` (and per-recipient descriptors) fresh on every send. **No parsing-into-state caching across sends** — a mid-session edit is picked up by the very next send. (In-session prompt-caching of recently-read tool output is fine; the invariant is a fresh read per send.)

## Conservative default

Triggers when **both** frontmatter and prose are silent in autonomous mode (no applicable field, or all listed channels missing; applicable hints like `quiet_hours` still take precedence). The agent then sends via the lowest-friction **tested** channel — default order email > push > SMS — and tags: `[reach: no preference applied — say if you'd like this routed differently]`. Interactive sessions don't need the default — they can just ask.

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
