# Team recipient — fan-out and shared-channel delivery modes

This reference shows both delivery modes a team recipient can use. A team is a
recipient descriptor with `kind: team` — it resolves at send-time to either a
list of members (fan-out) or a single group handle (shared-channel). The
descriptor decides; the agent does not need two send mechanisms.

Teams can be ephemeral (ad-hoc group assembled for one task) or enduring
(standing team). The examples below show one of each.

---

## Fan-out delivery

The agent iterates over the member list, applying each member's per-recipient
channel preferences independently. If one member prefers iMessage and another
prefers email, both get the message on their preferred channel.

File: `~/.reach/recipients/project-reviewers.md`

```markdown
---
lifetime: ephemeral
kind: team
created_at: 2026-05-23T16:00:00Z
created_via: in-session-mint
---

## Recipient

Ad-hoc group of reviewers for a single code review. Assembled for this task;
not expected to be reused.

## Delivery
delivery: fan-out
members: [alex, jordan, casey]

## Preferences

No team-level preferences. Per-member channel selection defers to each member's
own descriptor and the user's global preferences.

## Notes

Each member slug (alex, jordan, casey) must resolve to a descriptor under
`~/.reach/recipients/`. If a member descriptor is missing at send-time, the
agent surfaces the gap rather than silently skipping that member.
```

### Fan-out send-time behavior

1. The agent reads `project-reviewers.md` and sees `delivery: fan-out`.
2. For each member slug, the agent reads the member's individual descriptor
   (e.g., `recipients/alex.md`) to get their delivery handles and preferences.
3. The agent picks a channel per member — guided by the member's per-recipient
   preferences, the user's global preferences, and any in-session
   override.
4. The agent invokes the chosen channel's call shape once per member,
   substituting `{recipient}` with the member's handle for that channel.
5. Per-member outcomes are tracked. The agent knows which members received the
   message and which did not. Silent partial failure — where the agent cannot
   distinguish "delivered to everyone" from "delivered to 2 of 3" — is not
   acceptable.

### Why ephemeral

This team was assembled for one code review. The agent inferred
`lifetime: ephemeral` from context — the user said "notify the reviewers"
during a review session, not "set up a standing reviewer group." If the
user reuses the same group, the agent may suggest promoting to enduring.

---

## Shared-channel delivery

The agent sends once to a group handle — a Slack channel, a mailing list, a
group chat. No per-member iteration; the channel carries the message to all
group members through its own distribution mechanism.

File: `~/.reach/recipients/ops-oncall.md`

```markdown
---
lifetime: enduring
kind: team
created_at: 2026-05-23T10:00:00Z
created_via: setup-conversation
---

## Recipient

The on-call operations team. Rotation membership is managed outside reach (in
the team's scheduling tool); reach just knows the shared channel handle.

## Delivery
delivery: shared-channel
channel: slack
handle: #ops-oncall

## Preferences

Use this channel for time-sensitive operational alerts only. Routine updates
should go through individual team members, not the shared channel.

## Notes

The channel file for `slack` must support a `{recipient}` token that resolves
to a channel handle (not a person handle). The `#ops-oncall` value substitutes
into `{recipient}` in the slack channel's call shape.
```

### Shared-channel send-time behavior

1. The agent reads `ops-oncall.md` and sees `delivery: shared-channel`.
2. The agent looks up the named channel (`slack`) in `~/.reach/channels/`.
3. The agent invokes the channel's call shape once, substituting `{recipient}`
   with the group handle (`#ops-oncall`).
4. One send. No member iteration. Delivery outcome is a single success/failure
   for the group send.

### Why enduring

This is a standing team — the on-call rotation exists across sessions and
projects. Created during the setup conversation, not minted ad-hoc. Edits or
deletion follow the diff-quote confirmation discipline.

---

## What these examples show

- **Team is a kind, not a lifetime.** The fan-out example is ephemeral; the
  shared-channel example is enduring. Both are valid. All four combinations
  (ephemeral fan-out, enduring fan-out, ephemeral shared-channel, enduring
  shared-channel) work.

- **Two delivery modes, one send mechanism.** The agent resolves a single team
  slug, reads the descriptor, and either iterates (fan-out) or sends once
  (shared-channel). The mode is not the agent's choice — the descriptor decides.

- **Fan-out composes with per-member preferences.** Each fan-out member is an
  independent recipient with their own channel preferences. A team where one
  member prefers SMS and another prefers email just works — the agent picks
  channels per member.

- **Partial delivery tracking for fan-out.** Fan-out sends are per-member
  independent attempts. The agent must report which members received the
  message and which did not.

## What these examples do NOT show

- **Mixed-mode teams.** A team descriptor uses one delivery mode (fan-out or
  shared-channel), not both. If a team needs both — notify the Slack channel
  AND individually message each member — the agent composes two sends: one to
  the shared-channel team descriptor, one to a fan-out team descriptor (or to
  individual recipients directly). The composition lives in the agent's hand,
  not in the descriptor format.

- **Nested teams.** A fan-out member list can include team slugs (team A lists
  team B as a member). Reach resolves recursively. Circular references (team A
  lists team B, team B lists team A) are the agent's responsibility to detect
  and avoid at send-time — the descriptor format does not enforce acyclicity.

- **Individual recipients.** See `examples/recipient-individual.md` for the
  individual shape.
