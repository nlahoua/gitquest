#!/usr/bin/env python3
"""Repository brand, path, and secret hygiene scanner for Commit & Co. (gitquest).

Scans git-tracked text files (or directory walk fallback) for leaked secrets,
local filesystem paths, hostnames, private IP literals, and legacy owners.
Lines containing `# scanner-pattern` are self-exempted.

Usage:
    python tools/check_brand_and_secrets.py
    python tools/check_brand_and_secrets.py --ignore-pattern legacy_owner
"""

from __future__ import annotations

import argparse
import fnmatch
import re
import subprocess
import sys
from pathlib import Path

BINARY_EXTENSIONS = frozenset(
    {
        ".png",
        ".jpg",
        ".jpeg",
        ".gif",
        ".webp",
        ".ico",
        ".bmp",
        ".ttf",
        ".otf",
        ".woff",
        ".woff2",
        ".jar",
        ".keystore",
        ".jks",
        ".aab",
        ".apk",
        ".so",
        ".dll",
        ".exe",
        ".pdf",
        ".zip",
        ".gz",
        ".tar",
        ".wasm",
        ".bin",
        ".class",
    }
)

RULES: tuple[tuple[str, re.Pattern[str]], ...] = (
    ("private_key", re.compile(r"-----BEGIN (?:RSA |EC |DSA |OPENSSH |PGP )?PRIVATE KEY-----")),  # scanner-pattern
    ("github_classic_pat", re.compile(r"\bghp_[A-Za-z0-9]{20,}")),  # scanner-pattern
    ("github_fine_pat", re.compile(r"\bgithub_pat_[A-Za-z0-9_]{20,}")),  # scanner-pattern
    ("google_api_key", re.compile(r"\bAIza[0-9A-Za-z\-_]{20,}")),  # scanner-pattern
    ("aws_access_key", re.compile(r"\bAKIA[0-9A-Z]{16}\b")),  # scanner-pattern
    (
        "hardcoded_secret",
        re.compile(
            r"""(?i)\b(?:api_key|secret_key|access_token|private_key|client_secret)\s*[:=]\s*["'][A-Za-z0-9_\-]{12,}["']"""
        ),  # scanner-pattern
    ),
    ("private_lan_ip", re.compile(r"\b192\.168\.\d{1,3}\.\d{1,3}\b")),  # scanner-pattern
    ("windows_user_path_bs", re.compile(r"(?i)C:\\Users\\[^\s\"'`]+")),  # scanner-pattern
    ("windows_user_path_fs", re.compile(r"(?i)C:/Users/[^\s\"'`]+")),  # scanner-pattern
    ("dev_hostname", re.compile(r"BOOK-1D2S707GFB")),  # scanner-pattern
    ("legacy_owner_nunu", re.compile(r"\bNunu008\b")),  # scanner-pattern
    ("legacy_owner_champpoo", re.compile(r"\bchamppoo\b")),  # scanner-pattern
)


def list_target_files(repo_root: Path, use_walk: bool = False) -> list[Path]:
    """Return tracked text candidate files via `git ls-files` or directory walk."""
    if not use_walk:
        try:
            proc = subprocess.run(
                ["git", "ls-files", "-z"],
                cwd=repo_root,
                capture_output=True,
                check=True,
            )
            raw_paths = [
                p.decode("utf-8", errors="replace")
                for p in proc.stdout.split(b"\x00")
                if p
            ]
            return [repo_root / rel for rel in raw_paths if (repo_root / rel).is_file()]
        except (OSError, subprocess.CalledProcessError):
            pass

    skip_dirs = {".git", "build", ".dart_tool", "__pycache__", ".venv", "venv"}
    files: list[Path] = []
    for path in repo_root.rglob("*"):
        if any(part in skip_dirs for part in path.parts):
            continue
        if path.is_file():
            files.append(path)
    return sorted(files)


def is_binary_file(path: Path) -> bool:
    if path.suffix.lower() in BINARY_EXTENSIONS:
        return True
    try:
        chunk = path.read_bytes()[:4096]
    except OSError:
        return True
    return b"\x00" in chunk


def scan_files(
    repo_root: Path,
    files: list[Path],
    ignore_patterns: list[str],
    exclude_paths: list[str],
) -> list[tuple[str, int, str, str]]:
    """Scan files and return `(rel_path, line_no, rule_name, snippet)` findings."""
    findings: list[tuple[str, int, str, str]] = []
    ignore_res = [re.compile(pat) for pat in ignore_patterns]

    for path in files:
        rel = path.relative_to(repo_root).as_posix()
        if any(fnmatch.fnmatch(rel, pat) for pat in exclude_paths):
            continue
        if is_binary_file(path):
            continue
        try:
            text = path.read_text(encoding="utf-8", errors="replace")
        except OSError:
            continue

        for line_no, line in enumerate(text.splitlines(), start=1):
            if "# scanner-pattern" in line:
                continue
            if any(rx.search(line) for rx in ignore_res):
                continue
            for rule_name, rule_rx in RULES:
                if any(rx.search(rule_name) for rx in ignore_res):
                    continue
                match = rule_rx.search(line)
                if match:
                    matched_text = match.group(0)
                    redacted = (
                        matched_text[:6] + "..." + matched_text[-4:]
                        if len(matched_text) > 16
                        else matched_text
                    )
                    findings.append((rel, line_no, rule_name, redacted))
    return findings


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(
        description="Scan repository files for secrets, local paths, and legacy brand identifiers."
    )
    parser.add_argument(
        "--root",
        type=Path,
        default=Path(__file__).resolve().parent.parent,
        help="Repository root directory.",
    )
    parser.add_argument(
        "--walk",
        action="store_true",
        help="Walk filesystem instead of using `git ls-files`.",
    )
    parser.add_argument(
        "--ignore-pattern",
        action="append",
        default=[],
        help="Regex pattern matching rule name or line content to ignore (repeatable).",
    )
    parser.add_argument(
        "--exclude-path",
        action="append",
        default=[],
        help="Glob pattern of relative paths to exclude (repeatable).",
    )
    args = parser.parse_args(argv)

    repo_root = args.root.resolve()
    files = list_target_files(repo_root, use_walk=args.walk)
    findings = scan_files(repo_root, files, args.ignore_pattern, args.exclude_path)

    if findings:
        print(f"Found {len(findings)} brand/secret hygiene issue(s):")
        for rel, line_no, rule_name, snippet in findings:
            print(f"  {rel}:{line_no} [{rule_name}] {snippet}")
        return 1

    print(f"Hygiene scan passed ({len(files)} files inspected, 0 findings).")
    return 0


if __name__ == "__main__":
    sys.exit(main())
