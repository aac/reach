# Individual recipient — ephemeral, in-session mint

This is a reference recipient descriptor illustrating the *ephemeral individual*
case: the agent mints a descriptor on-the-fly when the user says "send
this to someone" and provides contact info. The descriptor lives at
`~/.reach/recipients/<id>.md` — in this example, `~/.reach/recipients/alex.md`.

The example illustrates the most common non-self recipient path: a one-off send
to someone who isn't the user. The agent infers `lifetime: ephemeral`
from context without asking. If the user reaches the same person again
later, the agent may suggest promoting to `enduring`.

---

```markdown
---
lifetime: ephemeral
kind: individual
created_at: 2026-05-23T14:30:00Z
created_via: in-session-mint
---

## Recipient

A colleague the user asked to notify about a deployment status. First-time
send; no prior recipient descriptor existed.

## Delivery
direct:
  - imessage: +15555550199
  - email: alex@example.com

## Preferences

No per-recipient preferences recorded. Channel selection falls through to the
user's global preferences in `~/.reach/preferences.md`.

## Notes

Minted during a CI-notification session. The user provided both a phone
number and an email address; the agent recorded both so channel selection can
apply the user's standing routing preferences (e.g., "use iMessage for
urgent, email for routine").
```

---

## What this example shows

- **Frontmatter.** The four required fields: `lifetime`, `kind`, `created_at`,
  `created_via`. `kind: individual` is the default — it could be omitted and
  the descriptor would still parse correctly, but explicit is clearer for a
  reference example.

- **Delivery: direct.** A list of (channel, handle) pairs. At send-time the
  agent picks a channel from this list, guided by the recipient's per-recipient
  preferences (empty here), the user's global preferences, and any
  in-session override. The handle for the chosen channel substitutes into
  `{recipient}` in that channel's call shape.

- **Ephemeral lifetime.** The agent created this descriptor for a specific send.
  After the send the agent may delete the file, retain it for potential
  promotion, or leave cleanup to a later session. The descriptor does not
  accumulate indefinitely — stale ephemeral cleanup is the agent's
  responsibility, but the timing is not prescribed.

- **In-session mint.** No setup conversation was needed. The user said
  "text Alex at 555-0199 about the deploy" and the agent wrote the descriptor,
  picked a channel, and sent — total interaction: 2–3 turns.

## What this example does NOT show

- **Enduring lifetime.** An enduring descriptor looks identical except
  `lifetime: enduring` in frontmatter. The behavioral difference: edits and
  deletions of enduring descriptors require diff-quote confirmation. Enduring
  descriptors are typically created during the setup workflow or promoted from
  ephemeral.

- **The `self` recipient.** `recipients/self.md` is a special case of an
  enduring individual — the user's own contact handles. It is the default
  recipient when no recipient is named in a send. Its delivery section lists the
  user's own handles across all configured channels.

- **Team recipients.** See `examples/recipient-team.md` for the team shape
  (fan-out and shared-channel delivery modes).
