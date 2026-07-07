---
name: New reference channel proposal
about: Propose a new reference channel file
title: 'channel: '
labels: channel
assignees: ''
---

Reach does not bundle channel files — agents and users author them during setup conversations. Reference channels exist only to illustrate credential modes or patterns not yet covered by the existing examples. If your channel illustrates a new credential mode or a meaningfully different pattern, it may be a candidate for inclusion as a reference.

**Channel**
What service or facility does this channel use? (e.g., Slack webhook, Telegram bot, email via SMTP)

**Credential mode**
How does this channel obtain credentials? Pick one:
- [ ] **Ambient auth** — uses an already-authenticated CLI, environment, or OS facility (like the existing iMessage/osascript example).
- [ ] **Conventional env vars** — reads credentials from standard environment variables or OS keychain.
- [ ] **Reach-managed credential store** — falls back to `~/.reach/credentials` (like the existing credential-store example).

If this credential mode is already covered by an existing reference channel, explain what's meaningfully different about this one.

**Send shape**
Describe the call shape the agent would use to send a message through this channel (e.g., a curl command, a CLI invocation, an API call).

**Security considerations**
- What permissions or access does this channel require?
- Are credentials scoped narrowly (e.g., a webhook URL vs. a full API token)?
- Are there risks if the channel file were shared (e.g., checked into a dotfiles repo)?
- Does the credential mode preserve reach's credential-locality preference (ambient > env > managed fallback)?

**Why this should be a reference channel**
What pattern or credential mode does this illustrate that the existing examples don't?
