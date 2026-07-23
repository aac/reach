# Setup workflow

Setup turns "I want to be reachable over Slack" into a working channel, and "send this to Alex" into a reachable recipient. Always interactive — no autonomous setup of a new channel or enduring recipient — and per-machine, per-channel, once. Per-channel knowledge (Pushover's API, iMessage AppleScript) comes from the agent's training, public docs, search, and the user.

Three concerns: **channel setup** (5-step spine writing a channel file), **recipient creation** (lightweight conversational), **environment file creation** (recording what's available so sends never re-scan). First-time setup runs all three (recipient creation at least writes `self`); a returning user adding a channel runs channel setup + environment update; an in-session "send this to X" runs recipient creation only.

---

## Channel setup — the 5-step spine

The five steps, their order, the step-1 probe sequence, and the step-2 credential-storage confirmation are **pinned**. Everything else (hand-holding, token paste vs. OAuth vs. app creation, test message text) is the agent's call. The pin exists so two fresh agents converge on the same wire.

### Step 1 — Probe ambient auth in order

Pinned order, first hit wins:

1. **`which <channel-cli>`** — an already-authed CLI on PATH becomes the credential carrier (named in `## Credentials`, invoked by the call shape); skip acquisition.
2. **Conventional environment variable** — e.g. `$SLACK_TOKEN`, `$PUSHOVER_USER_KEY`, `$DISCORD_WEBHOOK_URL`; the channel references it by name in `## Credentials`.
3. **OS keychain helper** — macOS Keychain (`security find-generic-password`), Linux Secret Service (`secret-tool`), Windows Credential Manager; the call shape pulls at invocation time.
4. **None → step 2** (credential acquisition).

Concrete probes the agent might run:

| Channel | `which` | env var | keychain |
| --- | --- | --- | --- |
| Slack | `which slack` (Slack CLI) | `$SLACK_TOKEN`, `$SLACK_BOT_TOKEN`, `$SLACK_WEBHOOK_URL` | `security find-generic-password -s slack-token` (macOS) |
| Pushover | (no canonical CLI) | `$PUSHOVER_USER_KEY` + `$PUSHOVER_APP_TOKEN` | `security find-generic-password -s pushover` |
| iMessage (macOS) | `which osascript` (ambient — the macOS user's iMessage session itself *is* the auth) | — | — |
| Email (SMTP) | `which msmtp` / `which mail` / `which sendmail` | `$SMTP_PASSWORD`, plus a `~/.msmtprc` if msmtp | macOS Keychain entry for the SMTP account |
| GitHub (issues as a channel) | `which gh` (and `gh auth status` to check it's authed) | `$GITHUB_TOKEN` | macOS Keychain for `gh:github.com` |
| ntfy.sh | `which ntfy` | `$NTFY_TOPIC` (or just hardcoded topic URL) | rarely keychained |

The probes are illustrative — new channels get new probes inferred from docs and environment. The pin is **the order**, not the commands. If the first hit is *misconfigured* (`gh` on PATH but `gh auth status` fails, `$SLACK_TOKEN` stale), surface it — don't silently fall through, same as the wire forbids at send-time.

### Step 2 — Walk through credential acquisition

Reached only if step 1 found nothing. The conversation shape is the agent's call (Pushover pastes a dashboard key, Slack may need OAuth or a custom app, SMTP needs host/port/credential); reach pre-bakes no per-channel onboarding scripts (see `pattern.md`, invariant 2).

**Pinned point:** *before writing anything to `~/.reach/credentials`, the agent confirms the storage location with the user.* This enforces the credential-locality order (ambient → conventional env / keychain → reach-managed) against an agent that would default to reach-managed just because reach is the substrate it knows:

> "I can store the token at `~/.reach/credentials` (chmod 600, gitignored), or you can paste it into your shell env yourself (`export PUSHOVER_USER_KEY=...` in `~/.zshrc`) and I'll point the channel file at the env var. Which do you prefer?"

If the user picks env / keychain, record the *reference* (env var name, keychain service/account) in the channel file, writing nothing to `~/.reach/credentials`. If reach-managed, create/append to `~/.reach/credentials` atomically, verify mode `0600`, and ensure it's gitignored. Format (`KEY=value` per line, or other) is implementation-defined; see `security.md`. A token pasted into chat still requires a storage confirmation before writing anywhere.

### Step 3 — Draft the channel file

At `~/.reach/channels/<channel>.md`, using the pinned template (see `wire.md`): `## Channel`, `## Capabilities`, `## Credentials`, `## Call shape`, `## Notes`, in order. The `## Call shape` uses `{recipient}` (full surface `{message}`, `{payload}`, `{recipient}`); a self-only channel may hardcode the handle (SKILL.md §6), but default to `{recipient}` so it's multi-recipient-ready without rework.

`## Capabilities` carries the channel's content limits — ceiling, click-through, durability (`wire.md`, "Content limits"). Write what you know at draft time and correct it from what step 4 actually shows; an unmeasured channel is a channel agents will over-fill later.

Write atomically — temp file in the same directory (e.g. `~/.reach/channels/.<channel>.md.tmp`) then `mv` onto the final path — so a concurrent reader never sees a half-written file. Equivalents (`flock`, `os.rename` after a buffered write) are fine. Contents (capabilities phrasing, notes, `## Credentials` wording) are the agent's; the wire pins names and order, not contents.

### Step 4 — Send a test message

Invoke the just-wired channel's call shape end-to-end (a literal "this is a test from reach"; text is convention, not contract) so any breakage surfaces before the channel is ready. Use the user's handle from `self` if it exists, else the handle given this conversation, else ask. Ask the user to confirm receipt; if not received, debug and re-test — setup does not end on an unconfirmed test.

The test send is also where the channel's limits get measured, since the answers are cheap here and expensive later. Send something long enough to find the ceiling and ask what arrived — the whole thing, a truncation, a split? If the delivered thing looks clickable, ask the user to click it and say where it landed; a click-through that opens an unrelated application is a finding, not a detail to skip. Note whether the content is still retrievable a minute later. Record all three in `## Capabilities` before calling the channel ready.

### Step 5 — Done

The channel is in `~/.reach/channels/`, available to every agent on the machine with the reach skill. No registration step — the registry is a directory, and writing the file *is* the install. Then proceed to recipient creation (first channel -> create `self`, plus any recipients discussed), environment file creation, and optionally an initial `preferences.md` (an adjacent conversation, not part of channel setup).

---

## Recipient creation

Lightweight conversational (2-3 turns), not a formal process — the agent creates a descriptor from context the user provides.

### The `self` recipient

During initial setup the agent creates `~/.reach/recipients/self.md` as the default recipient: `lifetime: enduring`, `kind: individual`, `created_via: setup-conversation`. Its `## Delivery` lists the user's handles per configured channel and accumulates an entry as each channel is added. See `recipient-descriptors.md` for the full shape.

### In-session recipient creation

"Send this to Alex at 555-1234" -> the agent infers the shape (slug `alex`, channel from handle format — phone -> iMessage/SMS, email -> email, `lifetime: ephemeral` for a one-off), writes `~/.reach/recipients/alex.md` atomically (`created_via: in-session-mint`, handle in `## Delivery`), and sends. No test send needed — the channel's test already validated it. The agent doesn't ask ephemeral vs. enduring; it infers, and may suggest promoting (a `lifetime: enduring` frontmatter edit) on a repeat send.

### Team recipient creation

Similarly conversational. The agent needs the members (fan-out) or the shared-channel handle, and whether ad-hoc (ephemeral) or standing (enduring), then writes `kind: team` with the delivery mode. For fan-out, each member needs its own descriptor — the agent creates missing ones as part of the conversation.

### What recipient creation is not

Not channel setup — no ambient probe, no credential acquisition, no 5-step spine; the channel must already exist. If the user names an unconfigured channel, the agent surfaces the gap and offers channel setup first.

---

## Environment file creation

After channel setup, the agent writes/updates `~/.reach/environment.md`, implementing the setup-time discovery / execution-time recall split — discover channels, tools, and credential locations once, recall at send time without re-scanning. Records: available channels and their auth mode; CLI tools with resolved paths; credential locations (keychain entry names, env var names, file paths — never the credentials). Written atomically with `chmod 600`, first at initial setup and updated (with `generated_at`) on each channel addition, entries not affected staying in place. Role covered in SKILL.md §9 and §10.

### Optional: the sender label

When this machine is one of several that send through the *same* channel account — two Macs whose iMessage both leaves as the owner's one Apple ID, a shared mailbox — the recipient can't tell which machine sent. The environment file MAY carry a `## Sender identity` section naming this machine so sends can be labeled. It's a setup-time decision because *which* channels need the label depends on how the accounts are wired — a fact the send-time agent can't rediscover.

Record two things in the section: the short label itself, and which channels carry it versus skip it. Channels whose transport doesn't convey the sending instance (a shared account) carry the prefix; channels that already identify the sender (a per-machine push app token, a distinct bot account, a local-desktop notifier read at the machine itself) skip it. A registry with no `## Sender identity` section is the default — no label, no prefix, exactly current behavior. The wire mechanics (message-content prefix, not a substitution token) are pinned in `wire.md`, "Sender identity"; a generic example is in `examples/environment.md`.

```markdown
## Sender identity

This machine's sender label is **`laptop`**. More than one machine sends
through the same accounts, so on channels where the transport doesn't convey
which machine sent — iMessage (every Mac sends as the one shared Apple ID) —
prefix the message with `[laptop] `. Channels that already identify the sending
instance skip the prefix: a per-machine Pushover app token carries its own app
name; a macOS notification appears only on this machine's own desktop.
```

---

## Sample setup conversation (first channel + recipient + environment)

> **User:** I want to be reachable over iMessage so my agents can text me when they finish overnight runs.
>
> **Agent:** Great — iMessage on macOS is one of the cleanest cases because the auth is ambient: whichever Apple ID you're logged into Messages with on this Mac is what reach will be sending as. Let me check that's the case. *(runs `which osascript`)* — `osascript` is on PATH, and Messages is the standard macOS app, so we're set on auth. No credentials to acquire.
>
> I'll draft the channel file at `~/.reach/channels/imessage.md` with the standard sections and an `osascript` call shape. It uses `{recipient}` and `{payload}` as substitution tokens so it works for anyone you want to reach over iMessage, not just you. *(writes the file atomically: temp file plus rename)*. Want to glance at it before I test?
>
> **User:** Sure, looks good.
>
> **Agent:** I need your phone number or iMessage handle for the test send, and I'll also use it for your `self` recipient descriptor. What number should I use?
>
> **User:** +1-555-867-5309.
>
> **Agent:** Sending the test now. *(runs the call shape with recipient="+15558675309", message="this is a test from reach", payload="")* — did you get a text from yourself?
>
> **User:** Yep, just buzzed.
>
> **Agent:** Done. I've set up three things:
>
> 1. **Channel:** `~/.reach/channels/imessage.md` — iMessage via osascript, ready for any recipient.
> 2. **Recipient:** `~/.reach/recipients/self.md` — your default recipient, with your iMessage handle.
> 3. **Environment:** `~/.reach/environment.md` — records that iMessage is available via ambient auth and osascript is at `/usr/bin/osascript`.
>
> Any agent on this machine with the reach skill can now send to you over iMessage. If you want to set up a second channel, add other recipients, or draft a `preferences.md` for routing preferences, those are separate conversations.

## Sample in-session recipient creation

> **User:** Can you text this deploy summary to Alex? Their number is 555-234-5678.
>
> **Agent:** *(creates `~/.reach/recipients/alex.md` with `lifetime: ephemeral`, `kind: individual`, delivery: `imessage: +15552345678`)* Done — I've created an ephemeral recipient for Alex and sent the deploy summary via iMessage. If you reach Alex again, I can promote them to an enduring recipient so the descriptor persists across sessions.

## Sandbox and environment constraints

Some execution environments restrict filesystem writes by default. When a sandbox is read-only, reading the registry and invoking a channel's call shape still work, but anything that mutates `~/.reach/` fails: setup steps that write `~/.reach/channels/` or `~/.reach/recipients/`, credential writes to `~/.reach/credentials`, and channels whose call shape itself writes to disk (file-based logs, local notification queues, inbox-style channels).

The principle: if reach sends or setup steps fail with permission errors in a constrained environment, the executor's filesystem policy is denying a write reach needs. Surface the gap rather than working around it silently, and widen the write grant to cover the paths reach must mutate — at minimum the registry root (`~/.reach/`). The specific mechanism for widening a grant is the harness's, not reach's; consult the packaging docs for the harness you're running under (e.g. the Codex notes in the project README).

---

## Cross-references

- **`recipient-descriptors.md`** — the recipient file shape, lifetime/kind axes, delivery modes, and lifecycle (creation, promotion, deletion).
- **`wire.md`** — the five required channel sections and their order are pinned there, along with atomic-write discipline and credential-resolution timing.
- **`preferences.md`** — the initial preferences conversation is adjacent to setup, not part of it. Per-recipient preferences live in recipient descriptors, not in the global preferences file.
- **`security.md`** — credential-store hygiene, the confirmation point in step 2, and provenance discipline for channel files and recipient descriptors.
