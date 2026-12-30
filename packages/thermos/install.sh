#!/usr/bin/env sh
# Symlink the thermos skills and subagents into Claude Code and Codex.
#
#   ./install.sh              install for both tools
#   ./install.sh --claude     Claude Code only (~/.claude/skills, ~/.claude/agents)
#   ./install.sh --codex      Codex only (~/.agents/skills, ~/.codex/agents)
#   ./install.sh --uninstall  remove the symlinks this script created
#
# If you install the Claude Code plugin from the marketplace instead
# (claude plugin marketplace add <repo>; claude plugin install thermos@agent-skills),
# run only `./install.sh --codex`, or the skills will be loaded twice.
set -eu

HERE=$(cd "$(dirname "$0")" && pwd)
PLUGIN="$HERE/plugins/thermos"
SKILLS="thermos thermo-nuclear-review thermo-nuclear-code-quality-review"
AGENTS="thermo-nuclear-review-subagent thermo-nuclear-code-quality-review-subagent"

do_claude=1; do_codex=1; uninstall=0
for arg in "$@"; do
  case "$arg" in
    --claude) do_codex=0 ;;
    --codex) do_claude=0 ;;
    --uninstall) uninstall=1 ;;
    *) echo "unknown option: $arg" >&2; exit 2 ;;
  esac
done

link() { # link <target> <linkpath>
  if [ -e "$2" ] && [ ! -L "$2" ]; then
    echo "skip  $2 (exists and is not a symlink; remove it first)"; return
  fi
  mkdir -p "$(dirname "$2")"
  ln -sfn "$1" "$2"
  echo "link  $2 -> $1"
}
unlink_if_ours() {
  if [ -L "$1" ] && [ "$(readlink "$1")" = "$2" ]; then rm "$1"; echo "rm    $1"; fi
}

for s in $SKILLS; do
  if [ $do_claude = 1 ]; then
    if [ $uninstall = 1 ]; then unlink_if_ours "$HOME/.claude/skills/$s" "$PLUGIN/skills/$s"
    else link "$PLUGIN/skills/$s" "$HOME/.claude/skills/$s"; fi
  fi
  if [ $do_codex = 1 ]; then
    if [ $uninstall = 1 ]; then unlink_if_ours "$HOME/.agents/skills/$s" "$PLUGIN/skills/$s"
    else link "$PLUGIN/skills/$s" "$HOME/.agents/skills/$s"; fi
  fi
done
for a in $AGENTS; do
  if [ $do_claude = 1 ]; then
    if [ $uninstall = 1 ]; then unlink_if_ours "$HOME/.claude/agents/$a.md" "$PLUGIN/agents/$a.md"
    else link "$PLUGIN/agents/$a.md" "$HOME/.claude/agents/$a.md"; fi
  fi
  if [ $do_codex = 1 ]; then
    if [ $uninstall = 1 ]; then unlink_if_ours "$HOME/.codex/agents/$a.toml" "$PLUGIN/codex/agents/$a.toml"
    else link "$PLUGIN/codex/agents/$a.toml" "$HOME/.codex/agents/$a.toml"; fi
  fi
done
echo "done. Restart open Claude Code / Codex sessions to pick up changes."
