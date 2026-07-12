# The wire -- what's pinned across fresh agents

These are the pieces of reach that are pinned because they live between fresh
agents that must interoperate without coordinating. Anything not enumerated
here is implementation-defined: agents diverging on it is signal, not failure.

If a section below names a constraint, it's load-bearing. If it doesn't, that's
deliberate -- over-specification is the failure mode for this skill.

## Channel file layout

**Path.** Channel files live at `~/.reach/channels/<channel>.md`. The directory
location is the default; the *convention of one file per channel under a known
directory* is the invariant. An agent operating in a substrate where `~/.reach/`
isn't writable picks an equivalent location and tells the user -- but the
one-file-per-channel shape doesn't move.

**Channel identifier.** The filename stem *is* the channel name. `pushover.md`
is the `pushover` channel; `imessage.md` is the `imessage` channel. Names in
`blocker_channels` and `routine_channels` (see "Preferences frontmatter"
below) reference these stems directly.

**Required sections, in order.**

```
## Channel
## Capabilities
## Credentials
## Call shape
## Notes
```

Section *names* are pinned and section *order* is pinned; section *contents*
are free-form prose. The order is pinned (not just presence) because a fresh
agent skimming a channel file looks for the next required section by name --
consistent order makes the read predictable instead of forcing a full-text
search. A `## Notes` section that shows up before `## Call shape` is a
malformed channel file (see "Atomic writes; malformed vs unknown-provenance"
below), not a stylistic choice.

See `examples/` for two channel files in this shape.

## Payload contract

**Shape.** Every reach send passes `(recipient?, message, payload?)` to the
channel's call shape. `recipient` is optional and defaults to `self` when
omitted; `message` is the required text content; `payload` is optional and
carries content of any shape the channel supports -- a URL, a file path, a
structured notification body, anything. The channel's `## Capabilities`
section governs what payload shapes it can carry.

**Substitution surface.** The agent's substitution surface is exactly
`{message}`, `{payload}`, and `{recipient}` -- literal braces, no doubling
(`{{message}}` is just text), no `$` prefix. Anything else in the call shape
(shell variables, channel-private placeholders, env var expansions) is
interpreted by whatever runs the call -- the shell, the HTTP framework,
`osascript` -- at the channel author's discretion. The agent does *not* sweep
the call shape looking for `${THIS}` or `$THAT` and try to fill them in. If
you see a brace token other than `{message}`, `{payload}`, or `{recipient}`,
it isn't a reach token.

**Backward compatibility: `{url}`.** An earlier reach version used `{url}` as the
payload token. A channel file that still carries `{url}` is tolerated — the agent
treats `{url}` as equivalent to `{payload}`. New channel files use `{payload}`.

**Absent-field substitution.** If a payload field is absent (a send with no
`payload`), the agent substitutes the empty string for that token before
passing the call shape to the runner. So a call shape line like:

```
osascript -e 'tell application "Messages" to send "{message} {payload}" to buddy "{recipient}"'
```

with `{message: "build broke", payload: undefined, recipient: "+15555555555"}`
renders as:

```
osascript -e 'tell application "Messages" to send "build broke " to buddy "+15555555555"'
```

-- trailing space and all. Channel authors who want different behavior
(conditionally omit a payload line, render a "(no link)" placeholder, etc.) do
that in their call-shape prose; the agent will not branch on payload presence.

## Recipient resolution

**How `{recipient}` resolves.** The `{recipient}` token in a channel's call
shape is filled from the recipient descriptor's `## Delivery` section. The
descriptor names one or more (channel, handle) pairs for direct delivery; the
handle matching the selected channel is the value that replaces `{recipient}`.
For example, a recipient whose delivery section lists
`[(imessage, +15555555555), (email, alice@example.com)]` resolves
`{recipient}` to `+15555555555` when sent via the imessage channel, and to
`alice@example.com` when sent via the email channel.

**Default recipient.** When no recipient is named in a send, the agent uses the
`self` recipient descriptor, so a call with just a message reaches `self` via the
user's preferred channel.

**Degenerate case: self-only channels.** When a channel will only ever reach
one recipient (the user's own iMessage, their own Pushover), the channel
file CAN hardcode the handle in `## Call shape` and omit the `{recipient}`
token. No `{recipient}` token is needed until the user wants to reach a
second person over the same channel.

**Missing handle.** If the selected channel has no matching handle in the
recipient descriptor's delivery section, that's a send-time gap -- the agent
surfaces it, not silently skips it. The channel can't reach this recipient;
the agent picks a different channel or asks the user for the missing
handle.

## Multi-recipient iteration

**Fan-out sends.** When a send targets multiple recipients (a list of slugs or
a team descriptor with `delivery: fan-out`), the agent iterates per recipient.
Each iteration is an independent send through the channel selected for that
recipient, applying that recipient's preferences and delivery handles. A
fan-out is iteration, not broadcast -- each member's per-recipient channel
selection applies independently.

**Shared-channel sends.** When a team descriptor uses `delivery: shared-channel`,
the agent sends once to the shared handle (a Slack channel, a mailing list, a
group chat) through the named channel. No per-member iteration.

**Partial delivery.** Multi-recipient sends can partially fail. The agent must
know per-recipient delivery outcomes -- which recipients received the message
and which did not. Silent partial failure, where the agent cannot distinguish
"delivered to everyone" from "delivered to some," is not acceptable. This is a
send-time pin: the agent tracks per-recipient status (delivered, failed,
skipped) and the outcome is available to the calling context.

The *reporting shape* for delivery outcomes is not pinned -- the agent may use
a structured return, a prose summary, per-recipient log entries, or whatever
fits. The requirement is that per-recipient status is available, not that it
takes a specific form.

## Delivery log

**Path.** Send attempts are recorded in an append-only JSON Lines file at
`~/.reach/delivery-log.jsonl`, beside `preferences.md`, `environment.md`, and
`credentials`. The directory location moves with the registry root when
`~/.reach/` isn't writable (same rule as the channel path); the
one-append-only-file-per-registry shape is the invariant.

**Why this is pinned.** The log only works if a *different* agent in a *later*
session can find it -- the same reason channel paths and `environment.md` are
pinned. SKILL.md §10 promises an autonomous send's failure surfaces "as a logged
event" and that the agent can answer "did it get through?" next session; with no
conventional location, each agent invents its own log spot (or none) and the
next session can't read it. Pinning the location is what makes the cross-session
promise satisfiable from the docs alone.

**Append-only discipline.** One record per send attempt, appended -- never
rewritten in place. Multi-recipient sends append one record per
(recipient, attempt), which is how partial-delivery outcomes (above) survive
beyond the calling context.

**Metadata only -- hard rule.** The log records *what was attempted and what
happened*, never message content. No message bodies, no payload contents, no
credentials -- ever. It is a local debugging aid, not a message archive:
nothing in it leaves the machine, and message content may be sensitive. This
mirrors the credential-store hygiene rule -- the log is a shareable artifact by
construction.

**Advisory field set.** Like the preferences frontmatter, a minimal field set is
advisory (hints a fresh agent can rely on), not an enforced schema: a timestamp,
the channel (filename stem), the recipient (slug), the outcome
(`sent` | `failed` | `skipped`), an error class on non-success, and a message id
or content hash to correlate an entry with a specific send. Extra fields are
fine; the exact record shape is implementation-defined. What's pinned is the
location, the append-only discipline, and the metadata-only rule.

**Best-effort write.** The log write never blocks or fails a delivery. On a
read-only sandbox (see `references/setup-workflow.md`, "Sandbox and environment
constraints") the send still proceeds and the log write is skipped -- a failed
log write is not a failed send.

## Credential resolution timing

The credential tier for a send is resolved when the channel is **selected**,
not when it's invoked. The agent picks the channel, locks in which credential
source the channel file will use (ambient -> conventional env -> reach-managed),
and *then* calls the runner. If the selected tier fails at send-time -- token
revoked, CLI missing, network gone -- the failure surfaces to the human
(interactive sessions) or is logged-and-skipped (autonomous sessions).

**Never silent fall-through to the next tier at send-time.** This rule
exists because silent fall-through is how the same message ends up sent
twice through two different accounts: tier 1 fails, tier 2 succeeds, then
the user's mail client (or whatever) retries tier 1 in the background and
delivers as well. Or worse: tier 1 succeeded but is invisible to the agent
(send-only API, no read-back), tier 2 then sends the duplicate. The hard
rule is: one selection, one attempt; failures escalate, they don't
silently retry on the next tier.

**Invocation failure (post-selection).** The same no-silent-fall-through principle extends to at-invocation failure -- when the selected channel fails mid-run (network gone, command non-zero, token revoked). Failures surface; they don't disappear. The agent's default response by mode (interactive: surface + offer fallback; autonomous: brief retry then escalate or log) is documented in SKILL.md §10 "Invocation failure."

For setup-time tier resolution (which is *different* -- probing what's
available before authoring a channel file), see "Setup probe order" below.

## Setup probe order

**Pinned order.** During setup, the agent probes for ambient auth in a fixed
order: `which <channel-cli>` -> conventional env var (e.g. `$SLACK_TOKEN`)
-> OS keychain helper. First hit wins. Falls through to the credential-store
path if none.

**Confirmation before storing.** Before writing to `~/.reach/credentials`, the
agent confirms storage location with the user. "I can store this in
`~/.reach/credentials` at chmod 600, or you can put it in your shell env
yourself -- preference?" This is on the wire (not just an etiquette nicety)
because skipping the confirmation is how an over-eager agent silently
violates the credential-locality preference order.

The full setup walk-through -- what each probe looks like, what to do when a
probe returns a misconfigured CLI, what the confirmation conversation
sounds like -- lives in `references/setup-workflow.md`. The order itself is
pinned here so fresh agents converge on it.

## Preferences frontmatter (advisory)

A YAML frontmatter block at the top of `preferences.md`. Three pinned fields
the agent can rely on:

- **`quiet_hours`** -- time range with timezone, e.g. `"23:00-07:00 America/New_York"`.
  Timezone is **required**; an omitted timezone is a setup gap the agent
  confirms with the user before relying on the field. (A frontmatter
  `quiet_hours: "23:00-07:00"` with no zone reads as ambiguous: the local
  zone of *what machine*? The agent's? The user's laptop's? The phone's?
  The user has to say.)
- **`blocker_channels`** -- ordered list of channel names for blocker-class
  urgency.
- **`routine_channels`** -- ordered list of channel names for routine messages.

**Missing-channel rule.** Channel names reference channel filename stems. If
a listed channel is missing from the channels directory (file moved, channel
removed, prefs drift), the agent treats the listed entry as not-present and
proceeds with the next entry. If all listed channels are missing, the
conservative default fires (see below).

**Frontmatter is hints, not rules.** The agent reads the frontmatter, applies
it where it applies, and continues to apply prose judgment for everything
else -- project overrides, content-type rules, mood, anything else the user
articulated in prose. A prefs file with no frontmatter is valid. A prefs
file that's *only* frontmatter is valid. Frontmatter is for the
cheap-to-pin dimensions where a structured field saves the agent some prose
parsing.

For longer prefs examples, see `references/preferences.md`.

## Frontmatter vs prose conflict resolution

On any conflict between a frontmatter hint and a prose statement, **prose
wins**. Frontmatter is for cheap-to-pin dimensions; prose is the authoritative
substrate. If `blocker_channels: [imessage, pushover]` is in frontmatter but
prose says "for the work-things project, never use personal iMessage -- use
email or Slack," then a work-things blocker goes to email or Slack, not
iMessage.

This rule means an agent can't satisfy itself by reading frontmatter alone
and skipping the prose. Both are required input on every send.

## Preferences re-read

The agent re-reads `preferences.md` fresh on every send. **No parsing-into-state
caching across sends.** Read the file, apply, send; next send, read the file
again. This is what makes mid-session edits stick reliably: a user can pop
open `preferences.md`, add "no Slack until tomorrow," save, and the very next
reach call honors it.

The cost -- a tiny re-read on every send -- is negligible. The benefit -- the
prefs file is always a live document -- is the whole point of using prose as
the substrate.

## Conservative default for silent prefs (autonomous mode)

**Trigger.** Fires when **both** frontmatter and prose are silent on the
situation in front of the agent -- frontmatter has no applicable field
(no `blocker_channels` for a blocker, etc.) and prose has no applicable
statement. Both silent. Not one or the other; both.

**Behavior.** Send via the lowest-friction tested channel -- default order
email > push > SMS, restricted to channels the user actually tested during
setup -- and tag the message with a one-line suffix:

```
[reach: no preference applied -- say if you'd like this routed differently]
```

This gives the user a feedback loop the next time they're in chat: the
suffix is a prompt to articulate the preference, not an error.

**Precedence.** Frontmatter hints that apply (e.g. `quiet_hours` blocks a
routine page at 02:00) take precedence over the conservative default.
Conservative default is the floor, not an override.

## Atomic writes; malformed vs unknown-provenance

**Atomic writes.** Setup writes channel files and recipient descriptors
atomically -- temp file + rename, or equivalent. Partially-written files must
not appear in the registry. (A crash mid-write that leaves a channel file with
the first 40 lines of an 80-line file is what this rule prevents.) Send-time
enumeration must never see a half-written file.

**Malformed files: skip silently.** Send-time enumeration skips malformed
channel files and recipient descriptors silently rather than crashing. A
hand-edit by the user mid-day that botches the YAML, removes a required
section, or otherwise breaks structure must not bring down all of reach.
**Malformed** here means: missing a required section, unparseable
YAML/markdown, sections out of the pinned order, otherwise structurally broken.

**Unknown-provenance is not malformed.** A *well-formed* file that appeared in
the registry without the agent authoring it during a setup conversation is
**unknown-provenance** -- not malformed. The handling is different.
Unknown-provenance files get surfaced to the user before first invocation
("I see `pagerduty.md` in your channels dir but I don't remember setting it
up -- where did this come from?"). They are *not* silently skipped, because
the silent skip would hide a planted-file attack from the user. Fresh agents
must distinguish:

- well-formed + agent-authored -> use
- well-formed + unknown provenance -> surface to user (see `references/security.md`)
- malformed -> skip silently

The malformed-vs-unknown-provenance distinction is a key security discipline.
Full treatment lives in `references/security.md`.

## Everything else

Everything not above is implementation-defined: channel file format details
beyond the pinned sections, recipient descriptor format details beyond the
pinned frontmatter fields and sections, prefs file structure beyond the pinned
frontmatter fields, credential store internals, environment file structure
beyond its recording-not-embedding rule, channel selection heuristics, retry
and failure semantics, partial delivery reporting shape. Agents diverging on
these is signal, not failure.
