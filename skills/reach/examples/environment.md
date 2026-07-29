<!-- Reference environment file (~/.reach/environment.md). Illustrative, not
     normative: it records what setup discovered so sends don't re-scan.
     Structure beyond "records locations, never credentials" is
     implementation-defined (see references/pattern.md, "Environment file").
     The `## Sender identity` section is the opt-in sender-identity feature —
     omit it entirely and sends behave exactly as they do without it. -->

## Channels available

| Channel            | CLI path            | Credential mode | Status |
|--------------------|---------------------|-----------------|--------|
| imessage           | /usr/bin/osascript  | ambient         | tested |
| pushover           | curl (HTTP API)     | reach-managed   | tested |
| macos-notification | /usr/bin/osascript  | ambient         | tested |

## Sender identity

This machine's sender label is **`laptop`**. More than one machine sends through
the same accounts, so on channels where the transport itself doesn't convey which
machine sent — iMessage (every Mac sends as the one shared Apple ID) — the agent
prefixes the message with `[laptop]` and a space. Channels that already identify the sending
instance skip the prefix: a per-machine Pushover app token carries its own app
name, and a macOS notification appears only on this machine's own desktop.

Delete this section to disable labeling — no label means no prefix, which is the
default and exactly the behavior of a registry that never had a label.

## Credential locations

- imessage, macos-notification — no external credentials (ambient auth).
- pushover — `PUSHOVER_USER_KEY` and `PUSHOVER_APP_TOKEN` in `~/.reach/credentials` (`chmod 600`).

## Notes

- imessage and macos-notification are macOS-local; neither works from a remote/CI environment.
- macos-notification shows a banner on the *local* Mac only and has no click-through.
- pushover works anywhere with network + the credential store; it is the only remote/push channel here.
