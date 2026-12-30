"""Report upstream changes to the review material listed in references/upstreams.json."""

import argparse
import json
import os
from pathlib import Path
import re
import subprocess
import sys
from tempfile import TemporaryDirectory


MANIFEST = Path(__file__).resolve().parents[1] / "references" / "upstreams.json"


def git(directory, *args):
    env = {key: value for key, value in os.environ.items() if not key.startswith("GIT_")}
    env.update(GIT_CONFIG_GLOBAL=os.devnull, GIT_CONFIG_NOSYSTEM="1",
               GIT_TERMINAL_PROMPT="0", GIT_ALLOW_PROTOCOL="https")
    return subprocess.run(
        ["git", "--literal-pathspecs", "-c", "core.hooksPath=/dev/null", *args],
        cwd=directory, env=env, stdin=subprocess.DEVNULL, capture_output=True,
        text=True, errors="replace", check=True, timeout=90,
    ).stdout


def objects(directory, revision, paths):
    entries = git(directory, "ls-tree", "-z", revision, "--", *paths)
    result = {}
    for entry in entries.split("\0"):
        if entry:
            identity, path = entry.split("\t", 1)
            result[path] = identity
    return result


def compare_sources(directory, repo, sources):
    git(directory, "init", "--bare", "--quiet", "--template=")
    baseline_refs = [
        f"+{pin}:refs/reviewed/{pin}" for pin in sorted({s["reviewed"] for s in sources.values()})
    ]
    git(directory, "fetch", "--quiet", "--no-tags", "--no-recurse-submodules",
        "--depth=1", "--filter=blob:none", f"https://github.com/{repo}.git",
        "+HEAD:refs/heads/upstream", *baseline_refs)
    tip = git(directory, "rev-parse", "refs/heads/upstream").strip()
    status = 0
    for name, source in sources.items():
        base, paths = source["reviewed"], source["paths"]
        old = objects(directory, base, paths)
        missing = sorted(set(paths) - old.keys())
        if missing:
            print(f"UNKNOWN {name}: missing at reviewed commit {base}: {', '.join(missing)}")
            status = 2
            continue
        new = objects(directory, tip, paths)
        changed = [path for path in paths if old[path] != new.get(path)]
        print(f"{'CHANGED' if changed else 'CURRENT'} {name}  {base} -> {tip}")
        if changed:
            for path in changed:
                print(f"  {path}" if path in new else f"  {path} (removed or moved)")
            print(f"  https://github.com/{repo}/compare/{base}..{tip}")
            status = max(status, 1)
    return status


def main():
    sources = json.loads(MANIFEST.read_text(encoding="utf-8"))
    if not isinstance(sources, dict) or not sources:
        raise ValueError("expected a nonempty mapping of upstream sources")
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--all", action="store_true", help="include occasional design references")
    parser.add_argument("source", nargs="?", choices=sorted(sources), help="check one source")
    args = parser.parse_args()
    if args.all and args.source:
        parser.error("choose either --all or one source")
    groups = {}
    for name, source in sources.items():
        if not isinstance(source, dict) or not isinstance(source.get("routine", False), bool):
            raise ValueError(f"invalid source entry for {name}")
        repo, pin, paths = source["repo"], source["reviewed"], source["paths"]
        if not re.fullmatch(r"[\w.-]+/[\w.-]+", repo) or not re.fullmatch(r"[0-9a-f]{40}", pin):
            raise ValueError(f"invalid repository or reviewed commit for {name}")
        if not isinstance(paths, list) or not paths or any(
            not isinstance(p, str) or any(part in ("", ".", "..") for part in p.split("/"))
            for p in paths
        ):
            raise ValueError(f"invalid watched paths for {name}")
        if name == args.source or args.all or (args.source is None and source.get("routine")):
            groups.setdefault(repo, {})[name] = source
    if not groups:
        raise ValueError("no routine sources configured")
    status = 0
    for repo, group in groups.items():
        try:
            with TemporaryDirectory(prefix="pr-review-upstream-") as directory:
                status = max(status, compare_sources(directory, repo, group))
        except (OSError, subprocess.SubprocessError) as error:
            detail = f"Git exited with status {error.returncode}" if isinstance(error, subprocess.CalledProcessError) else str(error)
            print(f"UNKNOWN {', '.join(group)}: {detail}", file=sys.stderr)
            status = 2
    return status


if __name__ == "__main__":
    try:
        sys.exit(main())
    except (KeyError, OSError, TypeError, ValueError) as error:
        print(f"Cannot check source manifest: {error}", file=sys.stderr)
        sys.exit(2)
