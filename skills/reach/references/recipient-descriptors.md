# Recipient descriptors — file shape, axes, lifecycle

A recipient descriptor is a markdown file at `~/.reach/recipients/<id>.md` telling the agent *who* to reach (channels describe *how*). At send-time the two compose: the agent picks a channel, resolves the recipient's handle for it from the descriptor's delivery section, and substitutes into the call shape. `<id>` is an agent-generated slug (`alex`, `care-team`, `ops-oncall`) — no hardcoded ID registry.

## File shape

```markdown
---
lifetime: ephemeral | enduring
kind: individual | team
created_at: <ISO 8601>
created_via: setup-conversation | in-session-mint | dotfiles-import
---

## Recipient
<who this person or group is — name, relationship, context. Free prose.>

## Delivery
<one of:
  - direct: a list of (channel, handle) pairs the agent can use to reach them
  - fan-out: members: [<recipient-id>, ...]
  - shared-channel: channel: <channel>, handle: <handle>
>

## Preferences
<optional per-recipient routing prefs — quiet hours, channel ordering, etc.
 Free prose.>

## Notes
<anything else worth recording.>
```

Section names and section order are pinned, same discipline as channel files.
Section contents are free-form prose. A `## Notes` section that shows up before
`## Delivery` is a malformed descriptor.

## Lifetime and kind axes

Two orthogonal axes; all four combinations valid.

### Lifetime

- **`ephemeral`** — minted in-conversation for a specific send; may be deleted after or retained for promotion. Inferred from context (one-off, ad-hoc) without asking.
- **`enduring`** — durable across sessions; edits follow diff-quote confirmation (same as preferences edits). Created during setup or promoted from ephemeral on repeat reach.

Default: one-off sends to someone new -> ephemeral; setup-created recipients -> enduring.

### Kind

- **`individual`** — a single person (or agent). Default if `kind` is omitted.
- **`team`** — a group, resolving at send-time to fan-out or shared-channel (below); one logical recipient even when delivery iterates. Can be ephemeral or enduring.

## Delivery modes

The `## Delivery` section names how the agent reaches this recipient. Three modes:

### Direct

(channel, handle) pairs; at send-time the agent picks a channel guided by the recipient's preferences, global preferences, and any override. The chosen channel's handle substitutes into `{recipient}`.

```markdown
## Delivery
direct:
  - imessage: +15555555555
  - email: alex@example.com
```

### Fan-out

Other recipient slugs; the agent reads each member's descriptor and iterates with independent per-member channel selection and preferences (iteration, not broadcast).

```markdown
## Delivery
delivery: fan-out
members: [alice, bob, carol]
```

Each member is an independent attempt; the agent tracks per-member outcomes — silent partial failure is not acceptable. Circular fan-out (A lists B, B lists A) is the agent's to detect and avoid; the format does not enforce acyclicity.

### Shared-channel

A single group handle — a Slack channel, mailing list, group chat. The agent sends once, no iteration.

```markdown
## Delivery
delivery: shared-channel
channel: slack
handle: #ops-oncall
```

The named channel file must support a `{recipient}` token resolving to a group handle (not a person handle).

## Lifecycle

**Creation** — three paths, each written atomically (temp file + rename):

1. **Setup conversation** (`created_via: setup-conversation`) — the agent creates `recipients/self.md` and any recipients the user names.
2. **In-session mint** (`created_via: in-session-mint`) — created on-the-fly on "send this to X" with contact info; `lifetime: ephemeral` inferred.
3. **Dotfiles import** (`created_via: dotfiles-import`) — appeared via sync or manual creation; treated as unknown-provenance until the agent reads it, confirms it's intentional, then uses it.

**Promotion** (ephemeral → enduring) is a `lifetime: enduring` frontmatter edit, not re-creation; the agent may suggest it on repeat reach (see the lifetime axis, SKILL.md §7, `examples/recipient-individual.md`).

**Deletion** — ephemeral recipients may be deleted or retained; unbounded-ephemeral cleanup is the agent's responsibility (timing not prescribed). Deleting an enduring recipient follows the diff-quote confirmation discipline.

**The `self` recipient** — created during setup (`lifetime: enduring`, `kind: individual`), holds the user's handles across channels, and is the default when no recipient is named. It makes explicit what a single-recipient setup would otherwise hardcode in the channel file.

## Provenance discipline

Unknown-provenance descriptors — appearing in `~/.reach/recipients/` without the agent having written them — are surfaced to the user before use, not silently trusted (same treatment as unknown-provenance channel files). A descriptor with malformed frontmatter (missing fields, sections out of order) is treated as malformed, not unknown-provenance — the agent surfaces it and offers to rewrite.

## Cross-references

- **`wire.md`** — `{recipient}` token, `(recipient?, message, payload?)` signature, partial-delivery requirement.
- **`preferences.md`** — per-recipient prefs in the descriptor's `## Preferences`; global prefs in `~/.reach/preferences.md`; the two compose at send-time.
- **`setup-workflow.md`** — descriptor creation during setup and in-session.
- **`security.md`** — provenance discipline parallels channel files.
