#!/usr/bin/env python3
"""Verify all local relative Markdown links across Commit & Co. documentation.

Checks `README.md`, `CONTRIBUTING.md`, `CHANGELOG.md`, `analysis/README.md`,
and all Markdown files under `docs/`. Skips external URLs (`http://`, `https://`,
`mailto:`) and same-document `#anchor` links, and ignores fenced code blocks and
inline code spans.

Usage:
    python tools/check_links.py
"""

from __future__ import annotations

import argparse
import re
import sys
from pathlib import Path
from urllib.parse import unquote

LINK_RE = re.compile(r"!?\[[^\]]*\]\(([^)]+)\)")
INLINE_CODE_RE = re.compile(r"`[^`]*`")
EXTERNAL_PREFIXES = ("http://", "https://", "mailto:", "tel:", "data:")


def collect_markdown_files(repo_root: Path) -> list[Path]:
    """Gather root docs, `analysis/README.md`, and all `docs/**/*.md` files."""
    targets: list[Path] = []
    for rel in ("README.md", "CONTRIBUTING.md", "CHANGELOG.md", "analysis/README.md"):
        candidate = repo_root / rel
        if candidate.is_file():
            targets.append(candidate)
    docs_dir = repo_root / "docs"
    if docs_dir.is_dir():
        targets.extend(sorted(docs_dir.rglob("*.md")))
    return targets


def _strip_target(raw_target: str) -> str:
    target = raw_target.strip()
    if target.startswith("<") and ">" in target:
        target = target[1 : target.index(">")].strip()
    else:
        # Handle optional Markdown title: path/to/file.md "title"
        parts = target.split()
        if parts:
            target = parts[0]
    return unquote(target)


def check_markdown_file(md_path: Path, repo_root: Path) -> list[tuple[int, str, str]]:
    """Return list of `(line_no, raw_target, reason)` for broken relative links."""
    broken: list[tuple[int, str, str]] = []
    in_fence = False
    lines = md_path.read_text(encoding="utf-8", errors="replace").splitlines()

    for line_no, line in enumerate(lines, start=1):
        stripped = line.lstrip()
        if stripped.startswith("```") or stripped.startswith("~~~"):
            in_fence = not in_fence
            continue
        if in_fence:
            continue

        cleaned = INLINE_CODE_RE.sub("", line)
        for match in LINK_RE.finditer(cleaned):
            target = _strip_target(match.group(1))
            if not target or target.startswith("#"):
                continue
            if target.lower().startswith(EXTERNAL_PREFIXES):
                continue

            # Remove fragment (#anchor) and query string (?...)
            file_part = target.split("#", 1)[0].split("?", 1)[0].strip()
            if not file_part:
                continue

            if file_part.startswith("/"):
                resolved = (repo_root / file_part.lstrip("/")).resolve()
            else:
                resolved = (md_path.parent / file_part).resolve()

            if not resolved.exists():
                broken.append((line_no, target, f"target not found ({resolved})"))

    return broken


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(
        description="Verify all relative Markdown links across documentation."
    )
    parser.add_argument(
        "--root",
        type=Path,
        default=Path(__file__).resolve().parent.parent,
        help="Repository root directory.",
    )
    args = parser.parse_args(argv)

    repo_root = args.root.resolve()
    md_files = collect_markdown_files(repo_root)
    all_broken: list[tuple[str, int, str, str]] = []

    for md_file in md_files:
        rel = md_file.relative_to(repo_root).as_posix()
        for line_no, target, reason in check_markdown_file(md_file, repo_root):
            all_broken.append((rel, line_no, target, reason))

    if all_broken:
        print(f"Found {len(all_broken)} broken relative link(s):")
        for rel, line_no, target, reason in all_broken:
            print(f"  {rel}:{line_no} -> {target} ({reason})")
        return 1

    print(f"Link check passed ({len(md_files)} Markdown files verified, 0 broken links).")
    return 0


if __name__ == "__main__":
    sys.exit(main())
