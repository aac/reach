# reach — orientation for agents

`reach` is a pattern + skill that lets an agent reach recipients through whatever channels the user has set up — SMS, email, push, chat, anything — guided by preferences the user controls. The shipped bundle (`skills/reach/`) is skill-only: no binary, no CLI, no MCP server. Adding a new channel never waits on reach — agents author channel files with the user during setup.

This file is for anyone (agent or human) working **on the reach skill bundle itself**. It is not how to *use* reach — that lives in the skill (`skills/reach/SKILL.md`).

## Core principles

These are the design principles that govern the skill. They override surface-level "completeness" or "be helpful" instincts when designing the skill or its references. **Read these before any design or implementation decision.**

- **Trust the agent.** Over-specification is the failure mode. If an agent could reasonably figure something out from the pattern + context, the skill must not prescribe it. The reference channel files are illustrative, not normative. Operational concerns (retry, failure semantics, channel-selection heuristics, preferences parsing) are agent responsibilities — the pattern doesn't dictate.
- **Pattern is the contract.** What's invariant: the per-user on-disk registry (channel files + recipient descriptors + preferences), the channel-file shape (instruction-shaped files describing a channel's call shape and credential needs), the prose preferences substrate, and the credential-locality preference (ambient → conventional env → reach-managed fallback). Everything substrate-specific — file-format details, registry-layout particulars — is illustration.
- **Non-prescriptive skill content.** SKILL.md surfaces choices; the agent (and user, when interactive) makes them. Lists of options, not recipes. Anti-pattern: "Do X, then Y, then Z." Pattern: "Here's the shape; here's what each piece means; pick what fits this user and this channel."
- **The user shapes the vocabulary.** Reach does not pre-bake an urgency taxonomy, a channel taxonomy, or a routing policy. Whatever dimension the user articulates a preference along — urgency, project, time-of-day, content-type, mood — that's the vocabulary. The agent interprets prose; the user can always override in the moment.
- **No channel knowledge in reach.** No Slack-knowledge, no Twilio-knowledge, no anything-specific knowledge. The reference channel files illustrate credential modes — they are not a curated channel library, and the bundle should not grow into one. Channel-specific competence belongs to the agent (from training, from docs, from search, and from the user during setup).
- **Per-user, not per-project.** Channels and preferences live with the user, once, across every project. Adding reach to a new project should be free; the channels are already there. The skill bundle and runtime registry are deliberately separate so the registry survives project hops.
- **Credentials stay out of agent context to the fullest extent possible.** Preferred order, every time: ambient auth (an already-authed CLI or environment) → conventional env vars / OS keychain → reach-managed credential store as fallback. Channel files describe credential *needs*; they never embed credential *contents*. They must be shareable artifacts — checkable into a personal dotfiles repo without leaking.
- **Setup is interactive; send adapts.** Adding a channel is by definition a conversation with the user — there is no autonomous setup of a new channel. Send-time decisions adapt: interactive sessions may confirm channel when preferences are ambiguous; autonomous sessions just decide. Don't conflate the two.
- **In-session-override authority is real.** A human override in chat ("text me about this", "don't use Slack tonight") is authoritative. The agent honors it. Promoting it to standing preferences requires explicit confirmation.
- **reach stands alone.** No dependency on any other tool; reach has no idea what produced a payload. Agents compose it with whatever else they're running — delivering a URL from a structured-input tool to someone away from chat is one natural composition, but it's a use case, not a coupling.
- **Skill content is harness-neutral; packaging is a separate layer.** SKILL.md and `references/` never branch on "for Cowork do X / for Claude Code do Y" — agents derive substrate choice from environmental constraints (does an ambient CLI exist? can I write to `~/.reach/`?), not from a harness label. Harness-specific artifacts (`.claude-plugin/plugin.json`, `.codex-plugin/plugin.json`, install instructions) live at the packaging layer around the skill bundle. The same skill bytes ship to every harness; only the wrapper changes. If skill content starts naming harnesses, that's the smell.
- **Security lives in its own reference (`references/security.md`).** SKILL.md stays focused on the pattern. Caveats don't dilute the value of the skill.

## Versioning

`skills/reach/SKILL.md` frontmatter carries a `version:` field, and both plugin manifests — `.claude-plugin/plugin.json` and `.codex-plugin/plugin.json` — carry the same `version`. The shared version string lets anyone eyeball-compare what's loaded in a harness against what's in this repo without diffing the full bytes. Any landing that changes skill content (`SKILL.md`, anything under `references/` or `examples/`) bumps all three version strings together — patch for tweaks, minor for new rules / references / examples / shape changes. Keep them lockstep; if they drift, the comparison signal dies.

## Testing the skill

The bar is **"can a fresh agent reach a recipient from the docs alone?"** — not "does the output match an existing implementation." Operational divergence (different retry behavior, different channel-selection order) is a sign the pattern is being derived independently from the docs, which is what we want. Convergence on the wire contract (channel path, recipient path, payload contract, credential-resolution timing) is a sign the docs pinned the right things. Both are validation. When a fresh-agent probe surfaces a "gap," distinguish a genuine doc ambiguity (pin it down — it belongs in the wire contract) from operational variation the agent is correctly absorbing (leave it implementation-defined). Default to implementation-defined; pin down only what genuinely belongs in the contract.

## Design docs

The binding design lives in this file (the principles above) and in `skills/reach/references/` — the pattern, the wire contract, the channel-file shape, the preferences substrate, the setup workflow, the security stance, and what's deliberately out of scope. Deeper design rationale and iteration history are kept maintainer-side and aren't part of the published tree. Read the references before any work that changes design semantics — a direction already considered and settled doesn't need to be re-litigated; open an issue to reopen one.

## Branch policy

Feature branches merge to `main` with `git merge --ff-only` (the maintainer integrates from the main checkout). A contributor working on a branch commits and pushes their branch and returns the branch name; the integration step is the maintainer's.

## Halt conditions

When work hits one of these, stop and surface it rather than silently expanding scope: spec ambiguity, a breaking change to land, scope that crosses into another issue, a defect deeper than the issue describes, or anything cross-repo.
