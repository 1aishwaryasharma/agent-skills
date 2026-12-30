#!/usr/bin/env bash
set -euo pipefail

port=$(cd -P "$(dirname "$0")/.." && pwd -P)
fixture=$(mktemp -d)
trap 'rm -rf -- "$fixture"' EXIT
mkdir -p "$fixture/port/scripts" "$fixture/port/upstream" "$fixture/origin/thermos/assets"
cp "$port/scripts/check-upstream.sh" "$fixture/port/scripts/"
export GIT_CONFIG_NOSYSTEM=1 GIT_CONFIG_GLOBAL="$fixture/gitconfig" GIT_ALLOW_PROTOCOL=file
git config --file "$GIT_CONFIG_GLOBAL" "url.file://$fixture/origin.insteadOf" https://github.com/cursor/plugins
fixture_git() {
  git -C "$fixture/origin" -c core.hooksPath=/dev/null -c user.name=Fixture \
    -c user.email=fixture@example.invalid "$@"
}
write_pin() {
  printf 'repo=https://github.com/cursor/plugins\npath=thermos\nsha=%s\n' "$1" > "$fixture/port/upstream/COMMIT"
}
check_status() {
  local expected=$1 status=0
  shift
  "$fixture/port/scripts/check-upstream.sh" "$@" > "$fixture/report" 2>&1 || status=$?
  if [[ $status != "$expected" ]]; then
    cat "$fixture/report" >&2
    echo "Expected status $expected, got $status" >&2
    exit 1
  fi
}

fixture_git init -q -b main --template=
echo first > "$fixture/origin/thermos/rubric"
fixture_git add .
fixture_git commit -qm "Initial rubric"
first=$(fixture_git rev-parse HEAD)
write_pin "$first"

echo logo > "$fixture/origin/thermos/assets/logo"
fixture_git add .
fixture_git commit -qm "Asset only"
check_status 0

echo second > "$fixture/origin/thermos/rubric"
fixture_git commit -qam "Changed rubric"
second=$(fixture_git rev-parse HEAD)
check_status 1
[[ $(cat "$fixture/report") == "upstream thermos changed: $first -> $second" ]]
check_status 1 --write-diff "$fixture/changes"
[[ $(head -n 1 "$fixture/changes") == "$second" ]]
grep -q '^+second$' "$fixture/changes"
[[ $(cat "$fixture/report") == "upstream thermos changed: $first -> $second" ]]
write_pin "$second"
check_status 0

# Keep the previous tip available while the default branch rolls back.
fixture_git tag retain-reviewed "$second"
fixture_git update-ref refs/heads/main "$first"
check_status 1
write_pin 0000000000000000000000000000000000000000
check_status 2
echo "Thermos update regression checks passed."
