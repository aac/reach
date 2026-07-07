## Channel

pushover — push notifications to the recipient's phone/desktop via the Pushover
HTTP API (`https://api.pushover.net/1/messages.json`). Token-based; no
ambient auth on any common machine. Credentials live in the reach-managed
credential store.

## Capabilities

- text, payload (URLs included via Pushover's `url` field; non-URL payloads
  inlined into the message body)
- length: Pushover caps the message at 1024 chars; longer payloads are
  truncated server-side
- attachments: not supported
- delivery: best-effort push to the recipient's registered Pushover devices

## Credentials

Reach-managed — Pushover requires two long-lived secrets:

- `$PUSHOVER_USER_KEY` — the user's account key (from the Pushover
  dashboard).
- `$PUSHOVER_APP_TOKEN` — the application token for the reach app the user
  registered during setup.

Both are loaded from `~/.reach/credentials`. That file uses the canonical
`KEY=value` format, one secret per line:

```
PUSHOVER_USER_KEY=uXXXXXXXXXXXXXXXXXXXXXXXXXXXXX
PUSHOVER_APP_TOKEN=aXXXXXXXXXXXXXXXXXXXXXXXXXXXXX
```

Setup-workflow invariants for this file (see `references/security.md`
§"Credential-store hygiene", must-fix #2):

- `~/.reach/credentials` is created `chmod 600`; the agent verifies and
  fixes mode on every write.
- The credentials file is **not** committed to a dotfiles repo. The
  channel directory is shareable; the credential store is not. A `.gitignore`
  entry covering `~/.reach/credentials` is part of setup.
- The channel file (this file) only names the env vars; it never embeds
  the secret values.

## Call shape

```sh
set -a
. ~/.reach/credentials
set +a

curl -s \
  --form-string "token=$PUSHOVER_APP_TOKEN" \
  --form-string "user=$PUSHOVER_USER_KEY" \
  --form-string "message={message}" \
  --form-string "url={payload}" \
  --form-string "url_title=Open" \
  --form-string "device={recipient}" \
  https://api.pushover.net/1/messages.json
```

`{message}`, `{payload}`, and `{recipient}` are substituted literally by the
agent at send time. `{recipient}` resolves from the recipient descriptor's
`## Delivery` section — for Pushover, this is typically a device name or
empty string (all devices). `{payload}` populates Pushover's `url` field; when
the payload is a URL, it becomes a clickable link. An empty `{payload}` is a no-op field for Pushover. The
`. ~/.reach/credentials` line sources the KEY=value file into the environment
so `$PUSHOVER_USER_KEY` and `$PUSHOVER_APP_TOKEN` resolve at curl-invocation
time; `set -a` / `set +a` keeps the export scope tight.

**Degenerate case (self-only).** When this channel will only ever reach the
user's own devices, the channel file CAN hardcode the device (or omit
the `device` field entirely to target all devices) and skip the `{recipient}`
token:

```sh
set -a
. ~/.reach/credentials
set +a

curl -s \
  --form-string "token=$PUSHOVER_APP_TOKEN" \
  --form-string "user=$PUSHOVER_USER_KEY" \
  --form-string "message={message}" \
  --form-string "url={payload}" \
  --form-string "url_title=Open" \
  https://api.pushover.net/1/messages.json
```

This is a valid simplification. No recipient
descriptor is consulted at send time. When the user wants to target
specific devices or reach other Pushover users, add the `{recipient}` token
back and map per-recipient handles in their descriptors.

## Notes

- This is the *credential-store credential-mode* reference. Pushover is a
  good illustration of that mode because: there is no widely-installed
  `pushover` CLI to lean on for ambient auth; auth is two static
  long-lived tokens rather than an OAuth dance or an OS-keychain handle;
  and the channel is not ambient-anywhere — the credentials have to come
  from somewhere reach controls.
- Not the only valid Pushover channel shape. A channel that inlines the
  payload into the message body (instead of using Pushover's `url` field)
  is equally fine; the contract is `{message}`, `{payload}`, and
  `{recipient}` substitution, not the specific HTTP wire shape.
- No delivery confirmation beyond the HTTP 200 from Pushover's API. The
  setup-time test send is the only health check; a revoked token fails
  silently forever after that (see `references/security.md`
  §"Channel-health monitoring", named-but-deferred #9).
- **Multi-recipient is by recipient descriptors, not by duplicating channel
  files.** If the user wants to reach themselves and a family member,
  the right shape is one channel file (`channels/pushover.md`) plus
  separate recipient descriptors (`recipients/self.md`,
  `recipients/spouse.md`), each with the appropriate Pushover device name
  or user key reference in their `## Delivery` section. The channel file
  stays singular; recipients vary.
