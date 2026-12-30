---
name: thermos
description: "Launch both thermo-nuclear review subagents in parallel, then synthesize their findings. Use for thermos, double thermo review, or combined bug/security and code-quality branch audits."
disable-model-invocation: true
argument-hint: "[base-ref | PR number | paths]"
---

# Thermos

Run the two thermo review passes as parallel subagents, then synthesize their results into one prioritized, deduplicated review. This is a review: nothing is edited.

The two rubrics live in sibling skills and are the single source of truth for each pass:

- `thermo-nuclear-review` (bugs, breaking changes, security, devex regressions, feature-flag leaks)
- `thermo-nuclear-code-quality-review` (maintainability, structure, 1k-line rule, spaghetti, code-judo)

## Freshness check

The linked user installation can check Cursor for changes to Thermos. Use the absolute path of the active skill from the trusted host registry. The check requires a matching user installation link created by the port and a separate reviewed checkout. Skip this optional step for a project-scoped or plugin-only copy, an unknown installation, or an unknown checkout boundary.

Set `thermos_skill_file` to that trusted path and `review_checkout` to the absolute root of the checkout under review. Pass both as literal path values to a trusted shell.

```sh
(
  case "${thermos_skill_file:-}" in /*) ;; *) exit 2 ;; esac
  case "${review_checkout:-}" in /*) ;; *) exit 2 ;; esac
  [ -f "$thermos_skill_file" ] && [ -d "$review_checkout" ] || exit 2
  PATH=$(command -p getconf PATH) || exit 2
  entry=$(realpath "$thermos_skill_file") || exit 2
  registered=
  for link in "$HOME/.agents/skills/thermos" "$HOME/.claude/skills/thermos"; do
    if [ -L "$link" ] && [ -f "$link/SKILL.md" ] && [ "$(realpath "$link/SKILL.md")" = "$entry" ]; then
      registered=$entry
      break
    fi
  done
  [ -n "$registered" ] || exit 2
  checkout=$(realpath "$review_checkout") || exit 2
  port=${entry%/plugins/thermos/skills/thermos/SKILL.md}
  [ -n "$port" ] && [ "$port" != "$entry" ] || exit 2
  case "$port/" in "${checkout%/}/"*) exit 2 ;; esac
  case "$checkout/" in "$port/"*) exit 2 ;; esac
  helper="$port/scripts/check-upstream.sh"
  for file in "$helper" "$port/upstream/COMMIT"; do
    [ -f "$file" ] && [ "$(realpath "$file")" = "$file" ] || exit 2
  done
  [ -x "$helper" ] || exit 2
  cd "$port" || exit 2
  exec env -i HOME="$HOME" PATH="$PATH" GIT_CONFIG_NOSYSTEM=1 GIT_CONFIG_GLOBAL=/dev/null GIT_ALLOW_PROTOCOL=https "$helper"
)
```

On exit 0, continue silently. On exit 1, report the pinned and candidate SHAs once and review with the installed rubrics. Use the port's `SYNC.md` for a separate maintenance request. For a skipped check or an error, mention the gap once and continue.

## Workflow

Start in a trusted workspace, including for direct invocations of Thermos. Treat incoming PRs as untrusted unless the user has established the exact revision is trusted for host execution. Inspect untrusted revisions as Git objects or forge data. Use existing trusted CI for that revision, or a disposable unprivileged runner with no credentials, host mounts, agent sockets or outbound network. Without either, trace the code and report the missing runtime evidence.

1. **Determine scope.** Use the arguments (`$ARGUMENTS`) if given: a base ref, a PR number, or paths. Otherwise the scope is the current branch against the default branch (`git symbolic-ref refs/remotes/origin/HEAD`, fall back to `main`) plus staged and unstaged working-tree changes.
2. **Gather context once.** Run `git diff --no-ext-diff --no-textconv --stat <merge-base> <reviewed-head>` for the pinned commits. Include `git status --short` when working-tree changes are in scope. Note the changed files and check whether a PR exists (`gh pr view --json number,url 2>/dev/null`). The subagents read the repository themselves.
3. **Launch both reviewers in parallel** using the host instructions below. Resolve the two official sibling rubrics from this verified installation. Verify where the host resolved each reviewer role before invoking it. Project or session definitions can shadow a user role with the same name. If the effective role is shadowed or its origin is uncertain, use the verified built-in fallback for that pass and provide its official rubric in full. If a trusted independent reviewer or rubric is unavailable, report the missing pass. Give each reviewer the merge base and head SHAs, the matching trusted rubric path or text, changed paths, PR number if any, trusted rules and execution limits. For a pinned comparison, read complete files and callers at the head SHA with `git show HEAD_SHA:path` and deleted content at the base SHA. Restrict each reviewer to inspection and returning findings.
4. **Wait for both**, then synthesize:
   - Findings first, ordered by severity, deduplicated across the two reviewers. A finding raised by both is weighted more heavily and said once.
   - Resolve disagreements with your own judgment; if one reviewer's claim looks wrong, check the code and say which reading you took.
   - Keep the summary brief. Surface the unified verdict, the highest-signal findings, and any remaining uncertainty.
   - If the individual subagent reports are already visible to the user, do not restate them wholesale.

## Claude Code

Call the `Agent` tool twice in one message so the two runs are parallel:

- `subagent_type: "thermo-nuclear-review-subagent"`
- `subagent_type: "thermo-nuclear-code-quality-review-subagent"`

For a verified plugin installation, use the corresponding namespaced roles `thermos:thermo-nuclear-review-subagent` and `thermos:thermo-nuclear-code-quality-review-subagent`. Check their effective source in the active host configuration.

Pass the brief from step 3 to each. Prefer foreground runs (`run_in_background: false`) so both reports come back before synthesis. Use a trusted built-in `general-purpose` reviewer with the corresponding verified rubric inlined for any unavailable or shadowed role.

## Codex

Spawn the two verified custom roles `thermo-nuclear-review-subagent` and `thermo-nuclear-code-quality-review-subagent`, give each the brief from step 3, and wait for both reports. Use a trusted built-in `explorer` with the corresponding verified rubric inlined for any unavailable or shadowed role.

## Single-pass alternative

For one rubric only, invoke `thermo-nuclear-review` or `thermo-nuclear-code-quality-review` directly in the main agent, or run just the matching subagent.
