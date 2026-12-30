#!/usr/bin/env bash
# Compare the two Thermos trees. Exit 0 if current, 1 on drift, 2 on any error.
set -eEuo pipefail
trap 'echo "Could not complete the Thermos upstream comparison." >&2; exit 2' ERR

port=$(cd -P "$(dirname "$0")/.." && pwd -P)
pin="$port/upstream/COMMIT"
repo=$(sed -n 's/^repo=//p' "$pin")
path=$(sed -n 's/^path=//p' "$pin")
reviewed=$(sed -n 's/^sha=//p' "$pin")
if [[ "$repo" != https://github.com/cursor/plugins || "$path" != thermos || ! "$reviewed" =~ ^[0-9a-f]{40}$ ]]; then
  echo "Invalid Thermos source or revision in $pin" >&2
  exit 2
fi

output=""
if (( $# )); then
  if [[ $# != 2 || $1 != --write-diff || -z $2 || -d $2 ]]; then
    echo "Usage: check-upstream.sh [--write-diff FILE]" >&2
    exit 2
  fi
  output=$2
fi

tmp=$(mktemp -d)
pending=""
trap '
  rm -rf -- "$tmp"
  if [[ -n "$pending" ]]; then rm -f -- "$pending"; fi
' EXIT

upstream_git() {
  GIT_TERMINAL_PROMPT=0 git --git-dir="$tmp/up.git" -c core.hooksPath=/dev/null "$@" 2>/dev/null
}
upstream_git init --quiet --bare --template=
upstream_git remote add upstream "$repo"
upstream_git fetch --quiet --filter=blob:none --no-tags --no-recurse-submodules upstream \
  '+HEAD:refs/check/latest' "+$reviewed:refs/check/reviewed"
head=$(upstream_git rev-parse refs/check/latest)
upstream_git cat-file -e "$reviewed:$path"
scope=("$path" ":(exclude)$path/assets")
diff_options=(--no-ext-diff --no-textconv --no-renames)
if upstream_git diff --quiet "${diff_options[@]}" "$reviewed" "$head" -- "${scope[@]}"; then
  echo "up to date: $path unchanged since $reviewed"
  exit 0
else
  status=$?
  if [[ $status != 1 ]]; then exit 2; fi
fi

echo "upstream $path changed: $reviewed -> $head"
if [[ -n "$output" ]]; then
  pending=$(mktemp "${output}.XXXXXX")
  {
    printf '%s\n' "$head"
    upstream_git diff "${diff_options[@]}" "$reviewed" "$head" -- "${scope[@]}"
  } > "$pending"
  mv -f -- "$pending" "$output"
  pending=""
fi
exit 1
