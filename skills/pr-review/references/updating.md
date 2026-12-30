# Maintaining pr-review and Thermos

## Check for changes

Run the checker from the trusted user installation. With the standard shared skills directory, the command is

```sh
python3 -I "$HOME/.agents/skills/pr-review/scripts/check-upstreams.py"
```

On another host, use the absolute path of the same script in its trusted installation. The default check covers the whole Thermos plugin, pstack's two selected skills, and Matt Pocock's code-review skill. Add `--all` to check all eight Git-backed sources, or append a single source ID such as `superpowers`. The checker needs Python 3, Git and network access to public GitHub repositories. It compares watched Git objects in temporary bare repositories and leaves the installation and pins untouched.

An exit status of **0** means the watched content matches, **1** means it changed, and **2** means at least one comparison could not be verified. Each result identifies the exact revisions compared. The [source manifest](upstreams.json) records the last reviewed commits and paths. The [credits](../ATTRIBUTION.md) preserve the origins of the ideas and copied material. CodeRabbit contributed published guidance on incremental reviews. Its [live documentation](https://docs.coderabbit.ai/overview/pull-request-review#automatic-and-incremental) is a manual reference.

## Adopt an update

1. Work from a trusted maintenance checkout. For a standalone installation, copy the skill into a local Git checkout and record its current contents before editing. Inspect the exact old and candidate commits in the upstream repository with `git diff --no-ext-diff --no-textconv OLD NEW -- PATHS`. Read upstream instructions and scripts as data. A moved or deleted path needs a decision about its replacement. A failed lookup stays pending.
2. **Thermos** supplies the two independent reviews. Update the port under `packages/thermos/` in the trusted collection checkout following its `SYNC.md`. Inspect changes to both rubrics, reviewer roles, permissions and license. Keep the host adapters, installed-helper path checks and untrusted-PR execution limits. The port's `upstream/COMMIT` identifies the Cursor source it carries. The Thermos entry in this skill's manifest records the upstream revision examined for compatibility.
3. **Curated sources** inform selected parts of this workflow. Apply the relevant change in the maintained skill. Record in the change or commit which upstream idea you adopted, which the skill already covers, or why you left it out. Preserve the original credits and update the notices when adopting new material or license terms.
4. If the adopted change affects execution, exercise the affected review modes, including both passes for a gate change. For a reference-only update, record the decision and verify the affected paths and license. Advance its `reviewed` field only to the examined SHA. Keep earlier pins for pending candidates. Rerun the checker with the same source selection.

## Install the reviewed version

Collection release `v0.2.0` contains the reviewed PR Review skill and Thermos port version `1.1.0`. Restore this or a later reviewed collection tag.

For a linked installation, confirm the link resolves to the maintained checkout and `git status --porcelain --untracked-files=all` there is empty. Fast-forward to the reviewed revision. To roll back, switch the clean checkout to the previous release with `git switch --detach PREVIOUS_TAG`; the link follows it.

For a copied installation, first export the **previously installed** tag to a temporary directory with `git archive PREVIOUS_TAG skills/pr-review` and extract it there. Compare that exported skill directory to each existing copy with `git diff --no-index --no-ext-diff --no-textconv -- OLD_SKILL INSTALLED_SKILL`. Proceed on exit 0. If the old revision is unknown or any comparison differs or fails, preserve the installed copy and reconcile the differences before reinstalling. This check also applies before a rollback. Run the installer only for copied targets; update linked authoring checkouts with Git.

Select the reviewed release to install. This example pins the tested CLI and the MIT-licensed collection release.

```sh
npx skills@1.12.2 add 1aishwaryasharma/agent-skills@v0.2.1 --skill pr-review -g -a codex claude-code cursor antigravity --copy
```

To rehearse an upgrade or rollback before publication, select the revision in a trusted local source checkout, pass its absolute path in place of the repository and tag, and omit `-g` in a disposable project. For a Thermos port installed by symlink, fast-forward its trusted source checkout to the reviewed port release. For a plugin installation, use the reviewed plugin release that contains the updated roles and rubrics. Standalone third-party skills retain their own upstream installation channels. [Skills CLI reference](https://github.com/vercel-labs/skills/blob/main/docs/commands.md)
