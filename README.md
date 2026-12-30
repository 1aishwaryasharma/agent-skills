# Agent Skills

A collection of reusable skills for coding agents. Each entry includes its installation steps, supported hosts and source credits.

| Skill | What it does | Hosts |
| --- | --- | --- |
| [PR Review](skills/pr-review/SKILL.md) | Quick feedback, deep review and focused rechecks after fixes | Codex, Claude Code, Cursor and Antigravity. Deep merge sign-off requires Thermos. |
| [Thermos](packages/thermos/README.md) | Runs independent bug/security and code-quality reviewers on the same revision | Claude Code and Codex |

## Install

Install PR Review from a tagged release:

```sh
npx skills@1.12.2 add 1aishwaryasharma/agent-skills@v0.2.1 --skill pr-review -g -a codex claude-code cursor antigravity --copy
```

For Thermos, clone the same release and register its skills **and** reviewer roles. Keep the checkout in a permanent location because the installation links to it.

```sh
git clone --branch v0.2.1 https://github.com/1aishwaryasharma/agent-skills.git
cd agent-skills
./packages/thermos/install.sh
```

Use `pr-review quick` for everyday feedback and `pr-review deep` when preparing to merge. You can also invoke Thermos directly. [Thermos installation options](packages/thermos/README.md)

## Updates and credits

Every Monday at 06:17 UTC the [upstream check](.github/workflows/upstream-check.yml) checks all eight tracked sources and the Thermos port's own pin. A change or failed comparison opens or updates an issue assigned to the maintainer. Updates are inspected before adoption. See the [maintenance and rollback guide](skills/pr-review/references/updating.md) and [Thermos sync guide](packages/thermos/SYNC.md).

[PR Review credits](skills/pr-review/ATTRIBUTION.md) · [Third-party notices](skills/pr-review/THIRD_PARTY_NOTICES.txt) · [Thermos license](packages/thermos/LICENSE) · [Cursor's original notice](packages/thermos/plugins/thermos/LICENSE)

## License

Original work in this collection is available under the [MIT License](LICENSE). Third-party material carries the terms and notices listed with each skill.
