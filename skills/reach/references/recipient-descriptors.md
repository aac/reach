# Recipient descriptors — file shape, axes, lifecycle

A recipient descriptor is a markdown file under `~/.reach/recipients/<id>.md`
that tells the agent *who* to reach. Channels describe *how*; recipient
descriptors describe *who*. The two compose at send-time: the agent picks a
channel, resolves the recipient's handle for that channel from the descriptor's
delivery section, and substitutes it into the channel's call shape.

The `<id>` is an agent-generated slug — typically the recipient's name or a
natural identifier (`alex`, `care-team`, `ops-oncall`). The agent chooses a
reasonable slug from context; there is no hardcoded ID registry.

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

Two orthogonal axes classify every recipient descriptor.

### Lifetime

- **`ephemeral`** — minted in-conversation for a specific send. May be
  deleted after the send completes, or retained for potential promotion to
  enduring. The agent infers ephemeral from context (one-off sends, ad-hoc
  requests) without asking the user to declare it.
- **`enduring`** — durable recipient that lives across sessions. Edits to
  enduring descriptors follow the diff-quote confirmation discipline (same
  rule as preferences edits). Created during setup conversations, or
  promoted from ephemeral when the same recipient is reached repeatedly.

Lifetime defaults: the agent uses judgment. One-off sends to someone new
default to ephemeral. Recipients created during the setup workflow default
to enduring.

### Kind

- **`individual`** — a single person (or agent). Default if `kind` is
  omitted in frontmatter.
- **`team`** — group recipient. Resolves at send-time to either fan-out or
  shared-channel delivery (see below). Treated as one logical recipient by
  the agent, even when delivery iterates over members. A team can be
  ephemeral (ad-hoc group assembled for one task) or enduring (standing
  team).

Kind and lifetime are independent. All four combinations are valid:
ephemeral individual, enduring individual, ephemeral team, enduring team.

## Delivery modes

The `## Delivery` section names how the agent reaches this recipient. Three
modes:

### Direct

A list of (channel, handle) pairs the agent can use. At send-time, the
agent picks a channel from this list guided by the recipient's preferences,
the user's global preferences, and any in-session override.

```markdown
## Delivery
direct:
  - imessage: +15555555555
  - email: alex@example.com
```

The handle for each channel is the value that substitutes into `{recipient}`
in the channel's call shape. When a channel has only one recipient (the
user themselves), the descriptor still works — the handle resolves
from `recipients/self.md`.

### Fan-out

A list of other recipient slugs. At send-time, the agent reads each
member's descriptor and iterates, applying per-member channel selection and
preferences independently. Fan-out is iteration over the member list, not
a broadcast primitive.

```markdown
## Delivery
delivery: fan-out
members: [alice, bob, carol]
```

Each member's delivery is an independent attempt. The agent must track
per-member outcomes — which members received the message and which did not.
Silent partial failure (where the agent cannot distinguish "delivered to
everyone" from "delivered to 3 of 5") is not acceptable.

Circular fan-out (team A lists team B as a member, team B lists team A) is
the agent's responsibility to detect and avoid at send-time. The descriptor
format does not enforce acyclicity; the agent does.

### Shared-channel

A single channel handle that reaches the group directly — a Slack channel,
a mailing list, a group chat. The agent sends once; no per-member iteration.

```markdown
## Delivery
delivery: shared-channel
channel: slack
handle: #ops-oncall
```

The channel file for the named channel must support a `{recipient}` token
that resolves to a group handle (not a person handle).

## Lifecycle

### Creation

Three paths produce a recipient descriptor:

1. **Setup conversation** (`created_via: setup-conversation`). During reach
   setup, the agent creates `recipients/self.md` as the default recipient
   and may create additional recipients the user names. Written
   atomically (temp file + rename), same discipline as channel files.

2. **In-session mint** (`created_via: in-session-mint`). The agent creates a
   recipient on-the-fly when the user says "send this to X" and
   provides contact info. The agent infers `lifetime: ephemeral` for one-off
   sends without asking. Written atomically.

3. **Dotfiles import** (`created_via: dotfiles-import`). A descriptor
   appeared in the directory via dotfiles sync or manual creation. Treated
   as unknown-provenance until surfaced to the user — the agent reads
   its contents, confirms with the user that the descriptor is
   intentional, then uses it. Same discipline as unknown-provenance channel
   files.

### Promotion

Promotion (ephemeral → enduring) is a frontmatter edit (`lifetime: enduring`), not a re-creation — the agent may suggest it when the same recipient is reached again. This path is covered in the lifetime axis above and in SKILL.md §7 (plus `examples/recipient-individual.md`), so it isn't elaborated further here.

### Deletion

Ephemeral recipients may be deleted after the send, or retained for
potential promotion. The agent should not accumulate unbounded ephemeral
files — cleanup of stale ephemeral descriptors is the agent's
responsibility, but the timing and policy are not prescribed.

Enduring recipients persist across sessions. Deletion of an enduring
recipient follows the diff-quote confirmation discipline — the agent
confirms with the user before removing.

### The `self` recipient

Created during setup. `lifetime: enduring`, `kind: individual`. Contains the
user's own contact handles across channels. This is the default
recipient when no recipient is named in a send — preserving current reach
behavior where the user is the implicit target.

The `self` descriptor makes explicit what a single-recipient setup would
otherwise hardcode directly in the channel file.

## Provenance discipline

Unknown-provenance descriptors — files that appear in `~/.reach/recipients/`
without the agent having written them — are surfaced to the user
before use, not silently trusted. The agent reads the descriptor's content,
asks the user whether it is intentional, and only then treats it as
a valid recipient. This is the same treatment reach applies to
unknown-provenance channel files.

A descriptor whose frontmatter is malformed (missing required fields,
sections out of order) is treated as malformed, not as unknown-provenance.
The agent surfaces the issue and offers to rewrite the file.

## Cross-references

- **`wire.md`** — the `{recipient}` substitution token, the
  `(recipient?, message, payload?)` send signature, and the partial-delivery
  requirement are pinned there.
- **`preferences.md`** — per-recipient preferences live in the descriptor's
  `## Preferences` section; global user preferences live in
  `~/.reach/preferences.md`. The two compose at send-time.
- **`setup-workflow.md`** — documents how recipient descriptors are created
  during setup and in-session.
- **`security.md`** — provenance discipline for descriptors parallels the
  treatment of channel files.
