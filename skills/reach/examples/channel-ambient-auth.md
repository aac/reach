## Channel

imessage — macOS iMessage via `osascript`. Ambient auth: the logged-in macOS user's iMessage account. Works wherever the user is signed in to Messages.app on their Mac.

## Capabilities

- text, payload (URLs render as link previews on the receiver's side; non-URL payloads inline)
- length: no hard limit; long messages may chunk
- attachments: not covered by this text-only shape
- delivery confirmation: none (see Notes)

## Credentials

Ambient — the macOS user's logged-in iMessage account. No token, env var, or entry in `~/.reach/credentials`. Assumes macOS with Messages.app signed in; off-Mac this channel is non-functional. Safe to commit to a dotfiles repo — no secrets, only substitution tokens.

## Call shape

```sh
osascript -e 'tell application "Messages" to send "{message} {payload}" to buddy "{recipient}"'
```

Substitution rules:

- `{message}`, `{payload}`, and `{recipient}` are substituted literally by the agent before invocation.
- `{recipient}` is resolved from the recipient descriptor's `## Delivery` section — typically a phone number or iMessage handle for this channel (e.g., `+15555550123`).
- If `{payload}` is absent, the substitution yields a trailing space inside the quoted string, which iMessage handles benignly.

Invocation is one-shot: the agent shells out, `osascript` returns, done. No long-lived process; no callback.

**Degenerate case (self-only).** When this channel will only ever reach the user themselves, the channel file CAN hardcode the recipient directly and skip the `{recipient}` token:

```sh
osascript -e 'tell application "Messages" to send "{message} {payload}" to buddy "+15555555555"'
```

This is a valid simplification. No recipient descriptor is consulted at send time; the send signature's `recipient` argument is ignored for this channel. The `self` recipient descriptor still exists and records the user's handles, but this channel doesn't consult it. When the user wants to reach a second person over iMessage, replace the hardcoded handle with `{recipient}` and add the per-person handles to recipient descriptors.

## Notes

- **Credential mode: ambient auth** — the operator's already-logged-in macOS iMessage session is the credential (reach's first-choice tier). Zero external setup; the channel file is fully shareable.
- **Multi-recipient is by recipient descriptors, not by duplicating channel files** — one `channels/imessage.md` plus separate `recipients/*.md`, each with its phone number in `## Delivery`; the `{recipient}` token resolves per-send.
- **Payload placement.** Put `{payload}` last — iMessage's link-preview keys on the trailing token.
- **No delivery confirmation.** `osascript` success means the AppleScript dispatched, not that it was delivered.
- **Not the only valid iMessage shape.** Illustrative, not normative; the pinned wire (section names + order, substitution tokens, payload contract) is what's binding.
