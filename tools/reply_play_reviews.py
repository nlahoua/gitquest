#!/usr/bin/env python3
"""Reply to closed Play-Review GitHub issues once a new version ships to Play Store."""

from __future__ import annotations

import argparse
import json
import os
import re
import sys
import urllib.request
from pathlib import Path
from typing import Any

from sync_play_reviews import MARKER_RE, github_request, load_service_account_json


def find_pending_reply_issues(issues: list[dict[str, Any]]) -> list[tuple[int, str]]:
    """Return `[(issue_number, review_id), ...]` for closed `play-review` issues not yet replied."""
    pending: list[tuple[int, str]] = []
    for issue in issues:
        if issue.get("pull_request"):
            continue
        labels = {str(lbl.get("name", "")) for lbl in issue.get("labels", [])}
        if "play-review" not in labels or "play-replied" in labels:
            continue
        body = str(issue.get("body") or "")
        match = MARKER_RE.search(body)
        if not match:
            continue
        issue_number = int(issue["number"])
        pending.append((issue_number, match.group(1)))
    return pending


def build_reply_text(version: str) -> str:
    """Return a concise German Google Play reply (within 350-char Play limit)."""
    clean_ver = re.sub(r"[^0-9A-Za-z.\-+]", "", version.strip()) or "aktuellen Version"
    text = (
        f"Vielen Dank für dein Feedback! Wir haben deinen Hinweis in "
        f"Version {clean_ver} umgesetzt. Viel Erfolg weiterhin mit Commit & Co.!"
    )
    return text[:350]


def post_play_reply(
    package_name: str,
    review_id: str,
    reply_text: str,
    service_account_json: str,
) -> None:
    """Call Google Play Developer API `reviews.reply`."""
    from google.oauth2 import service_account
    from googleapiclient.discovery import build

    info = json.loads(service_account_json)
    creds = service_account.Credentials.from_service_account_info(
        info,
        scopes=["https://www.googleapis.com/auth/androidpublisher"],
    )
    service = build("androidpublisher", "v3", credentials=creds, cache_discovery=False)
    service.reviews().reply(
        packageName=package_name,
        reviewId=review_id,
        body={"replyText": reply_text},
    ).execute()


def reply_to_closed_reviews(
    *,
    version: str,
    package_name: str,
    repo: str,
    token: str,
    service_account_json: str,
    dry_run: bool = False,
) -> int:
    """Fetch closed `play-review` issues without `play-replied` and post replies."""
    url = (
        f"https://api.github.com/repos/{repo}/issues"
        "?state=closed&labels=play-review&per_page=50"
    )
    issues = github_request("GET", url, token)
    pending = find_pending_reply_issues(issues)
    reply_text = build_reply_text(version)

    sent = 0
    for issue_number, review_id in pending:
        if not dry_run:
            post_play_reply(package_name, review_id, reply_text, service_account_json)
            github_request(
                "POST",
                f"https://api.github.com/repos/{repo}/issues/{issue_number}/labels",
                token,
                {"labels": ["play-replied"]},
            )
            github_request(
                "POST",
                f"https://api.github.com/repos/{repo}/issues/{issue_number}/comments",
                token,
                {"body": f"Automatische Antwort im Play Store fuer Version `{version}` gesendet."},
            )
        sent += 1
    return sent


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description="Reply to implemented Play Store reviews.")
    parser.add_argument("--version", required=True, help="Released version (e.g. 0.3.1).")
    parser.add_argument(
        "--package",
        default=os.environ.get("PLAY_PACKAGE_NAME", "de.commitco.gitquest"),
    )
    parser.add_argument("--dry-run", action="store_true")
    args = parser.parse_args(argv)

    sa_json = load_service_account_json(
        os.environ.get("PLAY_SERVICE_ACCOUNT_JSON", "")
    )
    repo = os.environ.get("GITHUB_REPOSITORY", "")
    token = os.environ.get("GITHUB_TOKEN", "")

    if not sa_json or not repo or not token:
        print(
            "::notice::Skipping Play review reply (missing PLAY_SERVICE_ACCOUNT_JSON or GitHub context)."
        )
        return 0

    sent = reply_to_closed_reviews(
        version=args.version,
        package_name=args.package,
        repo=repo,
        token=token,
        service_account_json=sa_json,
        dry_run=args.dry_run,
    )
    print(f"Posted {sent} Play Store review replies for version {args.version}.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
