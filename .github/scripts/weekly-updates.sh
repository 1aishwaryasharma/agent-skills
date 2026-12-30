#!/usr/bin/env bash
set -euo pipefail

report="$RUNNER_TEMP/skill-updates.md"
sources="$RUNNER_TEMP/skill-upstreams.txt"
thermos="$RUNNER_TEMP/thermos-upstream.txt"
source_status=0
port_status=0
python3 -I -B skills/pr-review/scripts/check-upstreams.py --all > "$sources" || source_status=$?
packages/thermos/scripts/check-upstream.sh > "$thermos" || port_status=$?
cat "$sources" "$thermos" >> "$GITHUB_STEP_SUMMARY"

title="Review upstream skill updates"
issue=$(gh issue list --state open --label upstream-sync --limit 100 --json number,author,title \
  --jq '.[] | select((.author.login == "github-actions[bot]" or .author.login == "app/github-actions") and .title == "Review upstream skill updates") | .number' | head -1)

if (( source_status == 0 && port_status == 0 )); then
  if [[ -n "$issue" ]]; then
    gh issue close "$issue" --comment "All tracked upstream content matches its reviewed revision."
  fi
  exit 0
fi

{
  echo "Review the upstream comparisons before adopting changes."
  echo
  awk '/^CHANGED / || /^  https:\/\/github\.com\// {print $0; print ""}' "$sources"
  if (( port_status == 1 )); then cat "$thermos"; fi
  if (( source_status > 1 || port_status > 1 )); then
    echo "At least one upstream comparison could not be verified. Inspect the weekly workflow logs."
  fi
  echo
  echo "[Maintenance guide](https://github.com/$GITHUB_REPOSITORY/blob/main/skills/pr-review/references/updating.md)"
} > "$report"

if [[ -z "$issue" ]]; then
  gh label create upstream-sync --color 0e8a16 --description "Upstream changes awaiting review" --force
  gh issue create --title "$title" --body-file "$report" --label upstream-sync --assignee "$GITHUB_REPOSITORY_OWNER"
else
  previous=$(gh issue view "$issue" --json body --jq .body)
  if [[ "$previous" != "$(cat "$report")" ]]; then
    gh issue edit "$issue" --body-file "$report"
    gh issue comment "$issue" --body "@$GITHUB_REPOSITORY_OWNER the list of upstream changes has been updated."
  fi
fi
(( source_status <= 1 && port_status <= 1 ))
