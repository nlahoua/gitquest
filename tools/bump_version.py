#!/usr/bin/env python3
"""Atomic version and Android build number bumper for Commit & Co. (gitquest).

Reads `pubspec.yaml` (`version: X.Y.Z+BUILD`) and `tool/version.txt` (`X.Y.Z`),
increments semantic version and strictly increments the Android `versionCode`,
and writes Play Store WhatsNew changelog files under
`fastlane/metadata/android/{de-DE,en-US}/changelogs/<build>.txt` (max 500 chars).
"""

from __future__ import annotations

import argparse
import re
import sys
from pathlib import Path

VERSION_LINE_RE = re.compile(
    r"^(version:\s*)(\d+)\.(\d+)\.(\d+)\+(\d+)(\s*(?:#.*)?)$",
    re.MULTILINE,
)

MAX_CHANGELOG_LEN = 500


def parse_pubspec_version(pubspec_text: str) -> tuple[int, int, int, int]:
    """Return `(major, minor, patch, build)` from `pubspec.yaml` text."""
    match = VERSION_LINE_RE.search(pubspec_text)
    if not match:
        raise ValueError(
            "Could not find `version: X.Y.Z+BUILD` line in pubspec.yaml."
        )
    return (
        int(match.group(2)),
        int(match.group(3)),
        int(match.group(4)),
        int(match.group(5)),
    )


def compute_next_version(
    current: tuple[int, int, int, int],
    part: str,
) -> tuple[int, int, int, int]:
    """Compute the next `(major, minor, patch, build)` tuple."""
    major, minor, patch, build = current
    next_build = build + 1
    if part == "major":
        return (major + 1, 0, 0, next_build)
    if part == "minor":
        return (major, minor + 1, 0, next_build)
    if part == "patch":
        return (major, minor, patch + 1, next_build)
    raise ValueError(f"Unsupported bump part: {part}")


def clamp_changelog(text: str, limit: int = MAX_CHANGELOG_LEN) -> str:
    """Trim changelog text cleanly to Play Store's 500-char limit."""
    cleaned = " ".join(text.strip().split())
    if not cleaned:
        return ""
    if len(cleaned) <= limit:
        return cleaned
    return cleaned[: limit - 1].rstrip() + "…"


def bump_repo_version(
    repo_root: Path,
    *,
    part: str = "patch",
    changelog_de: str = "",
    changelog_en: str = "",
    dry_run: bool = False,
) -> dict[str, str]:
    """Increment version in `pubspec.yaml` and `tool/version.txt` and emit changelogs."""
    pubspec_path = repo_root / "pubspec.yaml"
    version_txt_path = repo_root / "tool" / "version.txt"

    pubspec_text = pubspec_path.read_text(encoding="utf-8")
    current = parse_pubspec_version(pubspec_text)
    major, minor, patch, next_build = compute_next_version(current, part)
    new_semver = f"{major}.{minor}.{patch}"
    new_full = f"{new_semver}+{next_build}"
    tag = f"v{new_semver}"

    new_pubspec = VERSION_LINE_RE.sub(
        rf"\g<1>{new_full}\g<6>",
        pubspec_text,
        count=1,
    )
    if new_pubspec == pubspec_text:
        raise RuntimeError("Version replacement in pubspec.yaml produced no change.")

    default_de = (
        changelog_de.strip()
        or f"Version {new_semver}: Verbesserungen aus Nutzerfeedback und Stabilitaets-Updates."
    )
    default_en = (
        changelog_en.strip()
        or f"Version {new_semver}: Improvements from user feedback and stability updates."
    )
    text_de = clamp_changelog(default_de) + "\n"
    text_en = clamp_changelog(default_en) + "\n"

    if not dry_run:
        pubspec_path.write_text(new_pubspec, encoding="utf-8")
        version_txt_path.parent.mkdir(parents=True, exist_ok=True)
        version_txt_path.write_text(new_semver + "\n", encoding="utf-8")

        for locale, body in (("de-DE", text_de), ("en-US", text_en)):
            cl_dir = (
                repo_root
                / "fastlane"
                / "metadata"
                / "android"
                / locale
                / "changelogs"
            )
            cl_dir.mkdir(parents=True, exist_ok=True)
            (cl_dir / f"{next_build}.txt").write_text(body, encoding="utf-8")

    return {
        "previous_version": f"{current[0]}.{current[1]}.{current[2]}",
        "previous_build": str(current[3]),
        "version": new_semver,
        "build": str(next_build),
        "tag": tag,
    }


def write_github_outputs(path: Path, data: dict[str, str]) -> None:
    """Append `key=value` pairs to `$GITHUB_OUTPUT`."""
    with path.open("a", encoding="utf-8") as fh:
        for key, value in data.items():
            fh.write(f"{key}={value}\n")


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description="Bump Commit & Co. app version.")
    parser.add_argument(
        "--part",
        choices=("patch", "minor", "major"),
        default="patch",
        help="Semantic version segment to bump (default: patch).",
    )
    parser.add_argument("--changelog-de", default="", help="German Play release notes.")
    parser.add_argument("--changelog-en", default="", help="English Play release notes.")
    parser.add_argument(
        "--repo-root",
        type=Path,
        default=Path(__file__).resolve().parent.parent,
        help="Repository root directory.",
    )
    parser.add_argument("--dry-run", action="store_true", help="Compute only, no writes.")
    parser.add_argument(
        "--github-output",
        type=Path,
        default=None,
        help="Optional GITHUB_OUTPUT file path.",
    )
    args = parser.parse_args(argv)

    result = bump_repo_version(
        args.repo_root,
        part=args.part,
        changelog_de=args.changelog_de,
        changelog_en=args.changelog_en,
        dry_run=args.dry_run,
    )
    print(
        f"Bumped {result['previous_version']}+{result['previous_build']} -> "
        f"{result['version']}+{result['build']} ({result['tag']})"
    )
    if args.github_output is not None:
        write_github_outputs(args.github_output, result)
    return 0


if __name__ == "__main__":
    sys.exit(main())
