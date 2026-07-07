# Contributing

## Filing issues

Use GitHub Issues for bug reports and feature requests. Issue templates are provided, including one for proposing a new reference channel file.

For design proposals — changes to the skill content, the core pattern, or the references — read [`AGENTS.md`](AGENTS.md) first. It records the design principles and the reasoning behind them; a direction already considered and settled doesn't need to be re-litigated.

## The core principles matter

[`AGENTS.md`](AGENTS.md) lists the design principles that govern this project. They are not style preferences — each one heads off a specific failure mode. Read them before proposing changes to `skills/reach/SKILL.md` or anything under `skills/reach/references/`.

## Pull requests

- Keep changes focused. One concern per PR.
- reach is **skill-only** — no binary, no CLI. Changes are to the markdown skill bundle under `skills/reach/`.
- For skill content changes: bump the `version:` string in `skills/reach/SKILL.md`, `.claude-plugin/plugin.json`, and `.codex-plugin/plugin.json` together (CI checks they stay in lockstep), and add a matching `CHANGELOG.md` entry — patch for tweaks, minor for new rules/references/examples/shape changes. See [`AGENTS.md`](AGENTS.md) §Versioning.
- Reference channel files are each derived independently from the references; reach deliberately ships no curated channel library, so a new one should illustrate a credential mode or pattern not already covered.

## License

By contributing, you agree that your contributions will be licensed under the Apache License, Version 2.0.
