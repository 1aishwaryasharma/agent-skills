# Reviewing a later revision

Use a prior record from the conversation, the user, or a verified reviewer on the linked PR. Match the repository or PR, revision SHAs, scope, depth, passes, and open findings. Identify findings by behavior and cause so they survive a line move. Apply the [review environment](../SKILL.md#review-environment) to both the earlier and current revisions.

- **Same inputs.** Reuse covered work at the requested depth. Reopen an affected question for a new failing check, a changed requirement or rule, or new evidence. A request for fresh eyes gets a fresh pass. Quick-to-deep covers the full deep scope.
- **New head, same merge base.** When both commits are available, inspect `git diff --no-ext-diff --no-textconv <reviewed-head> <new-head>` end to end. This works for amended commits too. At the new head retest the prior blockers **and every requirement the delta touches**. Trace the affected callers and interactions between fixes. For a claimed regression test, check whether the same assertion would fail on the broken revision. Retain unaffected findings.
- **Changed target, parent, or contract.** Inspect the target-side delta for integration changes, even if the PR patch looks identical. Revisit affected layers and their combined behavior. For a changed shared contract, trace all affected consumers. Widen to the full current scope when impact cannot be bounded, a prior record is missing, or the old revisions cannot be compared.
- **Working tree.** Reuse only an identifiable snapshot, including the contents of relevant untracked files. Otherwise inspect the local changes afresh.

Report fixed, still open, and new findings once each. A passing suite or an author's claim alone cannot close a finding. Keep optional suggestions advisory. After the changed scope and open issues have been checked, stop. A request for merge readiness also requires [the Thermos gate](merge-gate.md).
