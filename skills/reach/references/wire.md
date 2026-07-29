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

Section *names* and *order* are pinned; *contents* are free-form prose. Order is pinned so a fresh agent can find the next required section by name instead of full-text searching. A `## Notes` section before `## Call shape` is a malformed channel file (see "Atomic writes; malformed vs unknown-provenance" below), not a stylistic choice.

See `examples/` for two channel files in this shape.

## Payload contract

**Shape.** Every reach send passes `(recipient?, message, payload?)` to the
channel's call shape. `recipient` is optional and defaults to `self` when
omitted; `message` is the required text content; `payload` is optional and
carries content of any shape the channel supports -- a URL, a file path, a
structured notification body, anything. The channel's `## Capabilities`
section governs what payload shapes it can carry.

**Substitution surface.** Exactly `{message}`, `{payload}`, and `{recipient}` -- literal braces, no doubling (`{{message}}` is just text), no `$` prefix. Anything else in the call shape (shell variables, channel-private placeholders) is interpreted by whatever runs the call, at the channel author's discretion; the agent does *not* sweep for `${THIS}` to fill in. A brace token other than the three reach tokens isn't a reach token.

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

-- trailing space and all. Channel authors wanting different behavior do that in their call-shape prose; the agent will not branch on payload presence.

## Sender identity (opt-in)

**The gap.** When several machines send through the *same* channel account --
two Macs whose iMessage both leaves as the owner's one Apple ID, a shared SMTP
mailbox -- the recipient can't tell which machine a message came from, and
depending on account aliasing the messages may even split across threads with no
label. The transport carries no sender-instance information.

**The label.** A registry MAY declare one short **sender label** naming the
machine or instance this registry belongs to. The registry is per-machine, so
there is one label per registry. Its conventional home is the environment file
(`~/.reach/environment.md`, a `## Sender identity` section) -- the machine-scoped
record, beside available channels and credential locations. It is *not* a routing
preference and does not belong in `preferences.md`.

**Unset = exactly current behavior.** No label declared -> no transform -> sends
are byte-for-byte what they are today. The feature is opt-in; no hostname is
auto-derived. It adds nothing until a label is written.

**When set, prefix the message on channels the transport doesn't self-identify.**
The agent prepends the label to the composed `message` -- a short prefix such as
`[laptop]` followed by a space -- for channels whose transport does *not* itself convey which
instance sent: a shared account every machine sends as (iMessage on one Apple ID,
a shared mailbox). Channels that already carry a distinct sender identity skip it
-- a per-machine bot account, a per-machine push app token, a CLI that stamps its
own instance, a local-desktop notifier the recipient reads at the machine itself.
Which channels need the prefix is a property of how the account is wired, a
setup-time fact; the `## Sender identity` declaration records it once (which
channels carry the label, which skip it) rather than the send-time agent
rediscovering it.

**It is message content, not a fourth substitution token.** The label is folded
into the `message` value the agent composes, before substitution; the pinned
surface stays exactly `{message}`, `{payload}`, `{recipient}`. Put the label on
the human-readable text, never `{payload}` -- a label wedged into a URL payload
breaks link previews. Channel files need no change; the transform lives entirely
in how the sending agent composes the message. The exact rendering (`[laptop]`
plus a space vs. another form) is the agent's -- each machine labels its own sends for a human
reader, so no cross-machine format agreement is needed.

## Content limits

**Declared in `## Capabilities`.** A channel file states three things a sending
agent cannot discover at send time and must not guess:

- **Ceiling** — how much content the channel delivers intact, and what happens
  past it (truncated silently, split, rejected). Where there is no practical
  ceiling, say that.
- **Click-through** — whether the delivered thing opens anything when the
  recipient acts on it, and *what it opens*. "Opens nothing" and "opens an
  unrelated application" are different facts; both belong in the file.
- **Durability** — whether the content is retrievable after the moment of
  delivery (a message in a thread) or transient (a banner that disappears).

**An undeclared ceiling is unknown, not unlimited.** A channel file that says
nothing about length has not been measured. Treat the silence as a reason to
keep content short, to prefer a channel that does declare a ceiling for
anything long, and as a setup gap to fill the next time the channel is touched.

**Checked at channel-selection time,** alongside credential-tier resolution.
The agent compares what it is shipping against the selected channel's declared
ceiling and click-through. Content over the ceiling means one of: select a
different channel, or split into a ping and a pointer (below). Handing
over-ceiling content to a channel that truncates silently is not acceptable —
the recipient gets a cut-off message with no route to the rest, while the
delivery log records a success.

## Ping and pointer

The split is the fallback, not the first choice. If a tested channel can carry
the whole content, holds it durably, and alerts the recipient on its own — a
chat thread such as iMessage typically does all three — send the whole content
there and skip the ping entirely. A notice on one channel pointing at a message
on another is two sends doing a job one channel could do. Reserve the split for
when no carrying channel fits the recipient or the moment, or the content
already lives at a file or URL by nature.

When the send does fall to a channel that can only carry a short or transient
notice, it splits in two:

- **The ping** — one short line under the ceiling: what happened, and where the
  rest is. It stands on its own — useful even if the pointer is never followed.
- **The pointer** — the full content, placed somewhere durable *before* the ping
  goes out and named in the ping: a file path, a URL, or a message already
  delivered over a channel that holds content.

Pinned: the pointer resolves without the ping (content that exists only inside
a truncating notice is not durable); the pointer exists before the ping is
sent; and the ping names it in a form the recipient can act on from the notice
alone — a path they can copy, a URL they can open. Where the channel supports a
real click-through, point it at the pointer; where it doesn't, spell the
pointer out in the text. A click-through that lands somewhere unrelated is
worse than none, and is a defect to fix or record in the channel file rather
than a quirk to live with.

## Recipient resolution

**How `{recipient}` resolves.** Filled from the recipient descriptor's `## Delivery` section: the descriptor names one or more (channel, handle) pairs, and the handle matching the selected channel replaces `{recipient}`. A delivery section `[(imessage, +15555555555), (email, alice@example.com)]` resolves `{recipient}` to `+15555555555` over imessage, `alice@example.com` over email.

**Default recipient.** No recipient named -> the `self` recipient descriptor.

**Degenerate case: self-only channels.** A channel that will only ever reach one recipient CAN hardcode the handle in `## Call shape` and omit the `{recipient}` token until a second person needs reaching.

**Missing handle.** If the selected channel has no matching handle in the descriptor, that's a send-time gap -- the agent surfaces it (picks a different channel or asks for the handle), not silently skips it.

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

**Why this is pinned.** The log only works if a *different* agent in a *later* session can find it. SKILL.md §10 promises an autonomous send's failure surfaces "as a logged event" answerable next session; with no conventional location, each agent invents its own spot and the next session can't read it.

**Append-only discipline.** One record per send attempt, appended -- never rewritten. Multi-recipient sends append one record per (recipient, attempt), so partial-delivery outcomes survive beyond the calling context.

**Metadata only -- hard rule.** Records *what was attempted and what happened*, never message content -- no bodies, payloads, or credentials, ever. A local debugging aid, not an archive; shareable by construction, mirroring the credential-store hygiene rule.

**Advisory field set.** A minimal field set is advisory, not a schema: a timestamp, the channel (filename stem), the recipient (slug), the outcome (`sent` | `failed` | `skipped`), an error class on non-success, and a message id or content hash. Extra fields fine; exact record shape is implementation-defined. Pinned: the location, append-only discipline, metadata-only rule.

**Best-effort write.** Never blocks or fails a delivery. On a read-only sandbox (see `references/setup-workflow.md`, "Sandbox and environment constraints") the send proceeds and the log write is skipped.

## Credential resolution timing

The credential tier is resolved when the channel is **selected**, not when it's invoked. The agent picks the channel, locks in the credential source (ambient -> conventional env -> reach-managed), and *then* calls the runner. If the selected tier fails at send-time, the failure surfaces (interactive) or is logged-and-skipped (autonomous).

**Never silent fall-through to the next tier at send-time.** Silent fall-through is how the same message gets sent twice through two accounts: tier 1 fails, tier 2 succeeds, then tier 1 delivers late in the background; or tier 1 succeeded invisibly (send-only API) and tier 2 duplicates it. The rule: one selection, one attempt; failures escalate, they don't silently retry on the next tier.

**Invocation failure (post-selection).** The same no-silent-fall-through principle extends to at-invocation failure -- when the selected channel fails mid-run (network gone, command non-zero, token revoked). Failures surface; they don't disappear. The agent's default response by mode (interactive: surface + offer fallback; autonomous: brief retry then escalate or log) is documented in SKILL.md §10 "Invocation failure."

For setup-time tier resolution (which is *different* -- probing what's
available before authoring a channel file), see "Setup probe order" below.

## Setup probe order

**Pinned order.** During setup, the agent probes for ambient auth in a fixed
order: `which <channel-cli>` -> conventional env var (e.g. `$SLACK_TOKEN`)
-> OS keychain helper. First hit wins. Falls through to the credential-store
path if none.

**Confirmation before storing.** Before writing to `~/.reach/credentials`, the agent confirms storage location with the user. This is on the wire, not etiquette: skipping it is how an over-eager agent silently violates the credential-locality preference order.

Full setup walk-through in `references/setup-workflow.md`; the order is pinned here so fresh agents converge on it.

## Preferences frontmatter (advisory)

A YAML frontmatter block at the top of `preferences.md`. Three pinned fields
the agent can rely on:

- **`quiet_hours`** -- time range with timezone, e.g. `"23:00-07:00 America/New_York"`. Timezone is **required**; an omitted timezone is ambiguous (local zone of which machine?) and a setup gap the agent confirms before relying on the field.
- **`blocker_channels`** -- ordered list of channel names for blocker-class urgency.
- **`routine_channels`** -- ordered list of channel names for routine messages.

**Missing-channel rule.** Channel names reference filename stems. A listed channel missing from the channels directory is treated as not-present; the agent proceeds with the next entry. If all are missing, the conservative default fires (below).

**Frontmatter is hints, not rules.** Applied where it applies; prose judgment covers everything else (project overrides, content-type rules, mood). A prefs file with no frontmatter, or *only* frontmatter, is valid.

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

The suffix is a feedback prompt to articulate the preference, not an error.

**Precedence.** Applicable frontmatter hints (e.g. `quiet_hours` blocking a routine page at 02:00) take precedence — the conservative default is the floor, not an override.

## Atomic writes; malformed vs unknown-provenance

**Atomic writes.** Setup writes channel files and recipient descriptors atomically -- temp file + rename, or equivalent. Partially-written files must not appear in the registry; send-time enumeration must never see a half-written file.

**Malformed files: skip silently.** Send-time enumeration skips malformed files rather than crashing -- a botched hand-edit must not bring down all of reach. **Malformed** means: missing a required section, unparseable YAML/markdown, sections out of pinned order, otherwise structurally broken.

**Unknown-provenance is not malformed.** A *well-formed* file the agent didn't author during a setup conversation is **unknown-provenance** -- surfaced to the user before first invocation, *not* silently skipped (silent skip would hide a planted-file attack). Fresh agents must distinguish:

- well-formed + agent-authored -> use
- well-formed + unknown provenance -> surface to user (see `references/security.md`)
- malformed -> skip silently

The malformed-vs-unknown-provenance distinction is a key security discipline.
Full treatment lives in `references/security.md`.

## Everything else

Everything not above is implementation-defined: channel/recipient/prefs format beyond pinned sections and fields, credential store internals, environment file structure beyond its recording-not-embedding rule, channel selection heuristics, retry and failure semantics, partial delivery reporting shape. Agents diverging on these is signal, not failure.
