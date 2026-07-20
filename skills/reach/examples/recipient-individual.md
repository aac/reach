# Individual recipient — ephemeral, in-session mint

The *ephemeral individual* case: the agent mints a descriptor on-the-fly when the user says "send this to someone" and provides contact info. Lives at `~/.reach/recipients/<id>.md` — here `~/.reach/recipients/alex.md`. The agent infers `lifetime: ephemeral` without asking; may suggest promoting to `enduring` on a repeat send.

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

- **Frontmatter** — the four required fields; `kind: individual` is the default (explicit here for clarity).
- **Delivery: direct** — (channel, handle) pairs; the chosen channel's handle substitutes into `{recipient}`.
- **Ephemeral lifetime** — created for one send; may be deleted, retained for promotion, or cleaned up later (timing not prescribed).
- **In-session mint** — no setup conversation; "text Alex at 555-0199" -> descriptor written, channel picked, sent in 2-3 turns.

## What this example does NOT show

- **Enduring lifetime** — identical except `lifetime: enduring`; edits/deletions then require diff-quote confirmation.
- **The `self` recipient** — an enduring individual holding the user's own handles; default when no recipient is named.
- **Team recipients** — see `examples/recipient-team.md`.
