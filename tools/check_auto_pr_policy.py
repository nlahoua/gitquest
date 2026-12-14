#!/usr/bin/env python3
"""Guardrail policy check for autonomous Play-Review pull requests.

Blocks auto-merge if an automated PR modifies sensitive workflows, build/signing
configs, Android permissions, economy formulas, or exceeds file/line caps.
"""

from __future__ import annotations

import argparse
import re
import subprocess
import sys
from pathlib import Path

SENSITIVE_PATH_PATTERNS: tuple[tuple[str, re.Pattern[str]], ...] = (
    ("github_workflow", re.compile(r"^\.github/workflows/")),
    ("gradle_signing", re.compile(r"^android/app/build\.gradle\.kts$")),
    ("android_manifest", re.compile(r"(^|/)AndroidManifest\.xml$")),
    ("economy_core", re.compile(r"^lib/core/economy")),
    ("security_scanner", re.compile(r"^tools/check_brand_and_secrets\.py$")),
    ("play_automation", re.compile(r"^tools/(sync_play_reviews|bump_version|check_auto_pr_policy|reply_play_reviews)\.py$")),
    ("pubspec_deps", re.compile(r"^pubspec\.(yaml|lock)$")),
)


def evaluate_policy(
    changed_files: list[str],
    *,
    total_changed_lines: int = 0,
    max_files: int = 15,
    max_lines: int = 800,
) -> tuple[bool, str]:
    """Return `(auto_merge_allowed, reason)` for a PR diff."""
    normalized = [p.strip().replace("\\", "/") for p in changed_files if p.strip()]
    if not normalized:
        return False, "Keine geaenderten Dateien erkannt."

    if len(normalized) > max_files:
        return (
            False,
            f"Zu viele geaenderte Dateien ({len(normalized)} > {max_files}) fuer Auto-Merge.",
        )

    if total_changed_lines > max_lines:
        return (
            False,
            f"Diff zu gross ({total_changed_lines} > {max_lines} Zeilen) fuer Auto-Merge.",
        )

    blocked_hits: list[str] = []
    for path in normalized:
        for rule_name, pattern in SENSITIVE_PATH_PATTERNS:
            if pattern.search(path):
                blocked_hits.append(f"{path} ({rule_name})")

    if blocked_hits:
        return (
            False,
            "Sensible Pfade erfordern menschliches Review: " + ", ".join(blocked_hits),
        )

    return True, f"Policy erfuellt ({len(normalized)} Dateien, {total_changed_lines} Zeilen)."


def collect_git_diff_stats(repo_root: Path, base_ref: str) -> tuple[list[str], int]:
    """Collect changed file paths and total added+deleted lines against `base_ref`."""
    proc = subprocess.run(
        ["git", "diff", "--numstat", f"{base_ref}...HEAD"],
        cwd=repo_root,
        capture_output=True,
        text=True,
        check=True,
    )
    files: list[str] = []
    total_lines = 0
    for line in proc.stdout.splitlines():
        parts = line.split("\t")
        if len(parts) < 3:
            continue
        added, deleted, path = parts[0], parts[1], parts[2]
        files.append(path)
        if added.isdigit():
            total_lines += int(added)
        if deleted.isdigit():
            total_lines += int(deleted)
    return files, total_lines


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description="Check auto-merge safety for Play PRs.")
    parser.add_argument("--base", default="origin/main", help="Base git ref.")
    parser.add_argument(
        "--files-from",
        type=Path,
        default=None,
        help="Optional newline-separated file list for offline checks.",
    )
    parser.add_argument("--max-files", type=int, default=15)
    parser.add_argument("--max-lines", type=int, default=800)
    parser.add_argument("--github-output", type=Path, default=None)
    parser.add_argument(
        "--repo-root",
        type=Path,
        default=Path(__file__).resolve().parent.parent,
    )
    args = parser.parse_args(argv)

    if args.files_from is not None:
        files = args.files_from.read_text(encoding="utf-8").splitlines()
        total_lines = 0
    else:
        files, total_lines = collect_git_diff_stats(args.repo_root, args.base)

    allowed, reason = evaluate_policy(
        files,
        total_changed_lines=total_lines,
        max_files=args.max_files,
        max_lines=args.max_lines,
    )
    allowed_str = "true" if allowed else "false"
    print(f"auto_merge_allowed={allowed_str} | {reason}")

    if args.github_output is not None:
        with args.github_output.open("a", encoding="utf-8") as fh:
            fh.write(f"auto_merge_allowed={allowed_str}\n")
            fh.write(f"policy_reason={reason}\n")
    return 0


if __name__ == "__main__":
    sys.exit(main())
