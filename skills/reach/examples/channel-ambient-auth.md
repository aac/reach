## Channel

imessage — macOS iMessage via `osascript`. Ambient auth: the logged-in macOS user's iMessage account. Works wherever the user is signed in to Messages.app on their Mac.

## Capabilities

- text, payload (URLs delivered as plain text — iMessage will typically render them as link previews on the receiver's side; non-URL payloads rendered inline)
- length: no hard limit; long messages may chunk on the receiver's side
- attachments: not covered by this text-only shape. iMessage itself carries files, and AppleScript can express a file send (`send POSIX file "/path" to buddy …`), though its reliability varies by macOS version — this reference sticks to text + payload
- delivery confirmation: none (see Notes)

## Credentials

Ambient — uses the macOS user's logged-in iMessage account. No external credentials required; no token, no env var, no entry in `~/.reach/credentials`. The channel file assumes the operator is running on macOS and has Messages.app configured and signed in. If the agent is running off-Mac (Linux CI, a remote box) this channel is non-functional — pick a different channel.

This channel file is safe to commit to a personal dotfiles repo: it contains no secrets — only substitution tokens, no hardcoded recipient handles.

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

- **Credential mode: ambient auth.** This is the reference channel for the *ambient-auth credential mode* — the operator's already-logged-in macOS iMessage session is the credential. Reach's credential-locality preference (ambient → conventional env / keychain → reach-managed store) places this mode first, and iMessage on macOS is the cleanest illustration: zero external credential setup, the auth state lives in the OS, and the channel file is fully shareable.
- **Multi-recipient is by recipient descriptors, not by duplicating channel files.** If the user wants to text themselves *and* a friend, the right shape is one channel file (`channels/imessage.md`) plus separate recipient descriptors (`recipients/self.md`, `recipients/alex.md`), each with the appropriate phone number in their `## Delivery` section. The channel file stays singular; recipients vary. The `{recipient}` token resolves to the correct handle per-send.
- **Setup-time configuration.** The channel file is authored during the setup conversation (§"Setup workflow" in SKILL.md). The user confirms that Messages.app is configured and iMessage is functional; the agent writes the channel file with the `{recipient}` token (or hardcoded handle for the self-only case). There is no runtime config file the channel reads — the call shape itself is the configuration.
- **Payload placement.** iMessage's link-preview behavior keys on the trailing token. If the payload is the load-bearing part of the message (e.g., a structured-input URL), put it last. The `{message} {payload}` ordering above is deliberate.
- **No delivery confirmation.** `osascript` returning success means the AppleScript dispatched, not that the message was delivered. Health-check is the setup-time test message; ongoing reliability is the operator's problem. If delivery confirmation matters for a use case, this is not the right channel.
- **Not the only valid iMessage channel shape.** This channel file illustrates one credential mode and one calling convention. A user could legitimately write a different iMessage channel — for instance, one that drives a different AppleScript path, or that uses a third-party CLI wrapper. The reference channels are illustrative, not normative; the pinned wire (section names + order, substitution tokens, payload contract) is what's binding.
