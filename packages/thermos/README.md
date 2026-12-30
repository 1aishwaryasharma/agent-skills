# Thermos

[Cursor's thermos](https://github.com/cursor/plugins/tree/main/thermos) branch review, ported to **Claude Code** and **Codex**.

Two read-only reviewers run in parallel over the current branch's diff and their findings are merged into one prioritized, deduplicated review:

- **thermo-nuclear-review**: bugs, breaking changes, security, devex regressions, feature-flag leaks.
- **thermo-nuclear-code-quality-review**: maintainability, structure, the 1k-line rule, spaghetti growth, "code judo" simplifications.

The rubrics are shared markdown. Only the orchestration glue differs per tool.

## Install

### Option A: symlinks (Claude Code and Codex)

```sh
git clone --branch v0.2.0 https://github.com/1aishwaryasharma/agent-skills.git
cd agent-skills/packages/thermos
./install.sh          # both tools
# ./install.sh --codex  # Codex only
```

The links follow this checkout. After inspecting an update, move the clean checkout to its reviewed tag. To restore a prior version, run `git switch --detach PREVIOUS_TAG` in the checkout. Collection tag `v0.2.0` includes Thermos port version `1.1.0`. Confirm that your source has the tag before installing. `install.sh --uninstall` removes the links.

### Option B: Claude Code plugin marketplace

```sh
claude plugin marketplace add 1aishwaryasharma/agent-skills
claude plugin install thermos@agent-skills
```

Plugin components are namespaced: the skill is `/thermos:thermos` and the agents are `thermos:thermo-nuclear-review-subagent` and `thermos:thermo-nuclear-code-quality-review-subagent`. The orchestrator handles both names. Codex has no plugin installer for these files, so pair Option B with `install.sh --codex`.

### Option C: vendor into a repository

Copy `plugins/thermos/skills/*` into the repo's `.claude/skills/` and `.agents/skills/`, `plugins/thermos/agents/*.md` into `.claude/agents/`, and `plugins/thermos/codex/agents/*.toml` into `.codex/agents/`. Everyone who clones the repo gets the review command.

## Use

| | Claude Code | Codex |
|---|---|---|
| Both reviewers, merged | `/thermos [base \| PR# \| paths]` | `$thermos [base \| PR# \| paths]` |
| Correctness and security only | `/thermo-nuclear-review` | `$thermo-nuclear-review` |
| Code quality only | `/thermo-nuclear-code-quality-review` | `$thermo-nuclear-code-quality-review` |

With no arguments the scope is the current branch against the default branch plus uncommitted changes. For an incoming PR, start in a trusted workspace and give the reviewers the exact revisions. Both reviewers are instructed to inspect code and return findings. Claude denies dedicated editing tools but retains Bash for inspection. Codex roles request a read-only sandbox; the active host determines the effective permissions.

## Layout

```
../../.claude-plugin/marketplace.json  collection marketplace
plugins/thermos/
  .claude-plugin/plugin.json         Claude Code plugin manifest
  skills/<name>/SKILL.md             shared rubrics + orchestrator (both tools)
  skills/<name>/agents/openai.yaml   Codex skill metadata
  agents/*.md                        Claude Code subagents
  codex/agents/*.toml                Codex custom agent roles
install.sh                           symlink installer
```

## Changes from the Cursor original

- Subagents read the repository themselves; the orchestrator passes scope (base ref, merge base, changed files, PR number) instead of pasting the diff twice.
- Reviewer roles and their rubrics are resolved from the trusted installation. Shadowed roles use verified built-in reviewers with the official rubric supplied explicitly.
- Scope accepts arguments and includes uncommitted changes by default.

## Staying in sync with Cursor

`upstream/thermos/` contains Cursor's plugin at the commit pinned in `upstream/COMMIT`, with assets omitted. Run `scripts/check-upstream.sh` to compare the tracked content. The included weekly GitHub Action can open an `upstream-sync` issue linking the pinned revisions on the default branch. Follow [the sync procedure](SYNC.md) to review and adopt an update.

## License

MIT. The review rubrics are from Cursor's thermos plugin, also MIT; its notice is kept at `plugins/thermos/LICENSE`.
