## Channel

desktop-notification — a native notification banner on the machine the agent is
running on, posted through the OS's scripting bridge. Ambient auth: it runs as
the logged-in desktop user. Local-only — this reaches the user *at* that
machine, not on a phone and not in CI.

Illustrative of the **limited-channel** case: a channel with a hard ceiling, a
click-through that goes somewhere unhelpful, and no durability. Not a normative
channel file — the pinned wire is what binds.

## Capabilities

- **text:** title, subtitle, body.
- **payload:** appended as plain text only. No link rendering.
- **ceiling:** roughly one short line of body text is reliably visible; longer
  bodies are **truncated silently** — no error, no ellipsis in some themes, and
  no way for the recipient to reach the cut-off remainder. Measured at setup;
  re-measure after an OS upgrade.
- **click-through:** clicking the banner opens the *scripting host* that posted
  it, not the content — a dead end for the recipient. An open-capable notifier
  binary (installed separately) can attach a real click-through target; without
  one, treat this channel as having none.
- **durability:** transient. The banner disappears; the notification-center
  entry holds the same truncated text and nothing more.
- **reach:** local desktop session only.

Consequence: this channel carries **pings**, never payloads. Anything the
recipient must read in full, or open, needs a pointer on a durable channel.

## Credentials

Ambient — none. No token, no env var, no entry in `~/.reach/credentials`.
Requires a logged-in desktop session; non-functional headless. Safe to commit
to a dotfiles repo: no secrets, no handles.

## Call shape

```sh
osascript -e 'display notification "{message}" with title "reach"'
```

`{message}` is substituted literally and must already be ping-sized — the
channel will not tell you when it isn't. There is no `{recipient}` token: the
recipient is whoever is at the local desktop (the degenerate self-only case,
SKILL.md §6). `{payload}` is deliberately **absent from this call shape** — a
payload appended here is truncated away or arrives unopenable. Put it in the
pointer instead.

When an open-capable notifier is installed, the call shape becomes something
like `notifier -message "{message}" -open "{payload}"`, where `{payload}` is a
URL or file the click-through actually opens. Only write that shape after
clicking a test notification and confirming where it lands.

## Notes

- **Ping + pointer is the whole usage pattern.** Write the full content
  somewhere durable first — a file under the registry or a working directory, a
  URL, or a message on a channel that holds text — then ping with one line
  naming it. `"nightly run finished, 3 failures — details: ~/reports/run.md"`
  is a good ping; the first 80 characters of the report is not.
- **The pointer must resolve without the ping.** If the only copy of the
  content is inside the notification, there is no pointer — just a truncation.
- **Order matters.** Write the pointer, then send the ping. A ping naming a
  file that doesn't exist yet is worse than no ping.
- **Log both.** The delivery-log record names the ping's channel; keeping the
  pointer's location in the record's context field is what lets a later session
  answer "where did that go?" (metadata only — never the content itself).
- **Suited to:** quiet-hours routine notices, "the long job finished", anything
  where the user is at this machine and the alternative is nothing. **Not
  suited to:** act-on-this links, anything long, anything the user needs later.
