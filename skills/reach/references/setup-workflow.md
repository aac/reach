# Setup workflow

Setup is the conversation that turns "I want to be reachable over Slack" into a working channel in the registry, and "send this to Alex" into a recipient the agent can reach. It is always interactive — there is no autonomous setup of a new channel or a new enduring recipient — and it is per-machine, per-channel, once. The skill teaches the meta-pattern; per-channel knowledge (how Pushover's API works, what an iMessage AppleScript looks like) comes from the agent's training, public docs, search, and the user during the conversation.

Setup has three concerns:

1. **Channel setup** — the 5-step spine that writes a channel file (no hardcoded recipient).
2. **Recipient creation** — a lightweight conversational workflow for declaring who to reach.
3. **Environment file creation** — recording what the machine has available so execution-time sends never need to scan.

The three concerns compose: a first-time setup runs channel setup → recipient creation (at least `self`) → environment file creation. A returning user adding a channel runs channel setup → environment file update. An in-session "send this to a new person" runs recipient creation only.

---

## Channel setup — the 5-step spine

The five steps below are **pinned**. The order is pinned, the ambient probe sequence in step 1 is pinned, and the credential-storage confirmation in step 2 is pinned. Everything else — how much hand-holding the agent gives, how token paste vs. OAuth vs. app creation gets resolved, what the test message looks like — is the agent's call. The pin exists so two fresh agents helping two different users converge on the same wire; the implementation freedom is everything in between.

### Step 1 — Probe ambient auth in order

Pinned probe order, first hit wins:

1. **`which <channel-cli>`.** Is there an already-authed CLI on PATH? If yes, treat that CLI as the credential carrier and skip credential acquisition entirely. The channel's `## Credentials` section names the CLI; the call shape invokes it.
2. **Conventional environment variable.** If no CLI, is there a conventional env var (e.g. `$SLACK_TOKEN`, `$PUSHOVER_USER_KEY`, `$DISCORD_WEBHOOK_URL`) already exported in the user's shell? If yes, the channel references the env var by name in `## Credentials` and the call shape reads it at invocation time.
3. **OS keychain helper.** If no env var, is there a credential under a conventional service/account name in the OS keychain (macOS Keychain via `security find-generic-password`, Linux Secret Service via `secret-tool`, Windows Credential Manager)? If yes, the channel's call shape pulls from the keychain at invocation time.
4. **None of the above → proceed to step 2** (credential acquisition).

Concrete probes the agent might run:

| Channel | `which` | env var | keychain |
| --- | --- | --- | --- |
| Slack | `which slack` (Slack CLI) | `$SLACK_TOKEN`, `$SLACK_BOT_TOKEN`, `$SLACK_WEBHOOK_URL` | `security find-generic-password -s slack-token` (macOS) |
| Pushover | (no canonical CLI) | `$PUSHOVER_USER_KEY` + `$PUSHOVER_APP_TOKEN` | `security find-generic-password -s pushover` |
| iMessage (macOS) | `which osascript` (ambient — the macOS user's iMessage session itself *is* the auth) | — | — |
| Email (SMTP) | `which msmtp` / `which mail` / `which sendmail` | `$SMTP_PASSWORD`, plus a `~/.msmtprc` if msmtp | macOS Keychain entry for the SMTP account |
| GitHub (issues as a channel) | `which gh` (and `gh auth status` to check it's authed) | `$GITHUB_TOKEN` | macOS Keychain for `gh:github.com` |
| ntfy.sh | `which ntfy` | `$NTFY_TOPIC` (or just hardcoded topic URL) | rarely keychained |

The probes are illustrative. New channels get new probes; the agent infers the conventional shape from the channel's docs and the user's environment. The pin is **the order**, not the specific commands.

If the first hit is *misconfigured* (e.g., `gh` is on PATH but `gh auth status` fails, or `$SLACK_TOKEN` is set but to a stale value), surface it to the user — don't silently fall through to the next tier. That kind of silent fall-through is exactly what the wire forbids at send-time (see `wire.md`); the same principle holds at setup time.

### Step 2 — Walk through credential acquisition

Reached only if step 1 found nothing usable.

The shape of this conversation is the agent's call. Channels differ wildly: Pushover is a paste-the-key-from-the-dashboard exchange, Slack may need an OAuth flow or a custom app, an SMTP account needs server hostname + port + credential, a self-hosted ntfy server needs a URL and maybe a topic password. The agent figures it out from the channel's docs and what the user already has. Reach does not pre-bake per-channel onboarding scripts; that is exactly the kind of "channel knowledge" the bundle deliberately doesn't carry (see `pattern.md`, invariant 2).

**Pinned point in this step:** *before writing anything to `~/.reach/credentials`, the agent confirms the storage location with the user.* The confirmation isn't a formality — it's the decisive moment where the credential-locality preference order (ambient → conventional env / keychain → reach-managed) is enforced against an overeager agent that would default to reach-managed storage just because reach is the substrate it knows.

The confirmation looks like:

> "I can store the token at `~/.reach/credentials` (chmod 600, gitignored), or you can paste it into your shell env yourself (e.g., add `export PUSHOVER_USER_KEY=...` to your `~/.zshrc`) and I'll point the channel file at the env var. Which do you prefer?"

If the user picks env / keychain, the agent records the *reference* in the channel file (the env var name, the keychain service/account pair) and writes nothing to `~/.reach/credentials`. If the user picks reach-managed, the agent creates / appends to `~/.reach/credentials` atomically, verifies the file mode is `0600` (creating it that way, or `chmod 600`-ing an existing file), and ensures the file is referenced from an appropriate gitignore. Format details (one `KEY=value` per line, or something else) are implementation-defined; see `security.md` for the reference choice.

When the user pastes a token directly into chat, the agent should still pause and confirm storage before writing it anywhere — pasted-in-chat does not by itself authorize reach-managed storage.

### Step 3 — Draft the channel file

The channel file goes at `~/.reach/channels/<channel>.md`, using the pinned section template (see `wire.md`): `## Channel`, `## Capabilities`, `## Credentials`, `## Call shape`, `## Notes`, in order.

The `## Call shape` uses `{recipient}` as a substitution token rather than a hardcoded phone number or handle. The full substitution surface is `{message}`, `{payload}`, and `{recipient}`. If the user is setting up a self-only channel and prefers to hardcode their own handle, that is a valid degenerate case (see SKILL.md §6), but the agent should default to `{recipient}` so the channel is ready for multi-recipient use without rework.

Write atomically: render the full content into a temp file in the same directory (e.g., `~/.reach/channels/.<channel>.md.tmp`), then `mv` it onto the final path. This guarantees that a concurrent agent reading the registry never observes a half-written channel file (see `wire.md`). The temp-file-and-rename idiom is the conventional shape; equivalents (writing through a `flock`, using `os.rename` after a fully-buffered write) are fine if the agent prefers.

Channel contents — capabilities phrasing, notes, exact `## Credentials` wording — are the agent's call. The wire pins section names and order, not their contents.

### Step 4 — Send a test message

Send a literal "this is a test from reach" through the channel the agent just wired. The exact message text is a convention, not a contract; the substantive requirement is that the agent invokes the channel's call shape end-to-end so any breakage (typo in the call shape, wrong substitution tokens, malformed credential reference) surfaces before the channel is treated as ready.

For the test send, the agent uses the user's own handle — either from the `self` recipient descriptor if it exists, or from the handle the user provided during this setup conversation. If no handle is available yet (e.g., this is the first channel and `self` hasn't been created), the agent asks the user for a test destination.

Ask the user to confirm receipt. If the user didn't receive it, the channel is not yet set up — debug the call shape and re-test. The setup conversation does not end on an unconfirmed test.

### Step 5 — Done

The channel is in `~/.reach/channels/`, the credential is wherever the user said to put it, and the channel is available to every agent on the machine that has the reach skill loaded. No reach-side registration step, no notification to flush — the registry is a directory, and writing the file *is* the install.

After channel setup completes, the agent proceeds to:

- **Recipient creation** — if this is the user's first channel, the agent creates the `self` recipient (see below). If additional recipients were discussed during setup, the agent creates those too.
- **Environment file creation** — the agent writes or updates `~/.reach/environment.md` (see below).
- **Preferences** — if this was the user's first channel, the agent may offer to walk through `preferences.md` and write an initial `~/.reach/preferences.md`. That's an adjacent conversation, not part of channel setup.

---

## Recipient creation

Adding a recipient is not a formal 5-step process. It is a lightweight conversational exchange — typically 2–3 turns — where the agent creates a recipient descriptor from context the user provides.

### The `self` recipient

During initial reach setup (first channel setup conversation), the agent creates `~/.reach/recipients/self.md` as the default recipient. The conversation:

> "I'll create your default recipient file at `~/.reach/recipients/self.md` with your contact handles across the channels we just set up."

The `self` descriptor is `lifetime: enduring`, `kind: individual`, `created_via: setup-conversation`. Its `## Delivery` section lists the user's handles for each configured channel. As the user adds channels, the `self` descriptor accumulates handles — each channel addition appends an entry to the delivery section.

See `recipient-descriptors.md` for the full file shape and lifecycle.

### In-session recipient creation

When the user says "send this to Alex at 555-1234," the agent creates a recipient on-the-fly:

1. **Infer the shape from context.** The user named a person and a handle. The agent picks a slug (`alex`), selects the appropriate channel from the handle format (a phone number suggests iMessage or SMS; an email address suggests email), and infers `lifetime: ephemeral` for a one-off send.

2. **Write the descriptor.** `~/.reach/recipients/alex.md` with `lifetime: ephemeral`, `kind: individual`, `created_via: in-session-mint`, and the handle mapped to the appropriate channel in `## Delivery`. Written atomically.

3. **Send.** No test send is required for recipient creation — the channel's test already validated the channel works; the recipient is just a handle. The agent proceeds directly to the send.

The agent does not ask the user to declare ephemeral vs. enduring — it infers from context. One-off sends to someone new default to ephemeral. If the user sends to the same person a second time, the agent may suggest promoting to enduring. Promotion is a frontmatter edit (`lifetime: enduring`), not re-creation.

### Team recipient creation

Creating a team recipient is similarly conversational. The agent needs to know:

- Who the members are (for fan-out) or what the shared channel handle is (for shared-channel delivery).
- Whether the team is ad-hoc (ephemeral) or standing (enduring).

The agent writes a descriptor with `kind: team` and the appropriate delivery mode. For fan-out teams, each member must have their own recipient descriptor — the agent creates missing member descriptors as part of the team-creation conversation.

### What recipient creation is not

Recipient creation is not channel setup. Creating a recipient does not probe for ambient auth, acquire credentials, or run the 5-step spine. The channel must already exist. If the user names a channel that isn't set up ("send this to Alex via Slack" but there's no `~/.reach/channels/slack.md`), the agent surfaces the gap and offers to run channel setup first.

---

## Environment file creation

After channel setup completes, the agent writes or updates `~/.reach/environment.md` recording the user's reach substrate state. The environment file implements the setup-time discovery / execution-time recall split: discover available channels, tools, and credential locations once during setup, then recall them at send time without re-scanning.

### What gets recorded

- **Channels** — which channels are available and their auth mode (ambient, keychain, env var, reach-managed).
- **Tools** — CLI tools the agent may need at send time, with their resolved paths.
- **Credential locations** — where each credential lives (keychain entry names, env var names, file paths), never the credentials themselves.

### When it's written

- **First setup** — after the first channel setup conversation completes, the agent writes `environment.md` from the discovered state.
- **Channel addition** — each subsequent channel setup appends to or updates the relevant sections. The `generated_at` timestamp updates; entries not affected by the change stay in place.

### How it's written

Atomically (temp file + rename), with `chmod 600`, consistent with the discipline for all reach registry files. The agent confirms the file looks right before finishing the setup conversation — the environment file is part of the setup output, not a background artifact.

The environment file's role — setup-time discovery and execution-time recall — is covered in SKILL.md §9 (environment file creation) and §10 (reading the registry fresh on every send).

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
