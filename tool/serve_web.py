#!/usr/bin/env python3
"""Local static HTTP server for Flutter Web / WASM previews (`build/web`).

Sets explicit MIME types for `.wasm`, `.js`, `.mjs`, `.json`, `.css`, `.svg`,
and disables browser caching (`Cache-Control: no-store, no-cache, must-revalidate`)
for deterministic local testing.

Usage:
    python tool/serve_web.py --port 8080 --dir build/web
"""

from __future__ import annotations

import argparse
import functools
import http.server
import mimetypes
import sys
from pathlib import Path

MIME_OVERRIDES: dict[str, str] = {
    ".wasm": "application/wasm",
    ".js": "application/javascript; charset=utf-8",
    ".mjs": "application/javascript; charset=utf-8",
    ".json": "application/json; charset=utf-8",
    ".css": "text/css; charset=utf-8",
    ".html": "text/html; charset=utf-8",
    ".svg": "image/svg+xml",
    ".png": "image/png",
    ".webp": "image/webp",
    ".ttf": "font/ttf",
    ".woff2": "font/woff2",
}


class NoCacheWebHandler(http.server.SimpleHTTPRequestHandler):
    """HTTP request handler with WASM/JS/JSON MIME types and no-cache headers."""

    extensions_map = {
        **http.server.SimpleHTTPRequestHandler.extensions_map,
        **MIME_OVERRIDES,
    }

    def end_headers(self) -> None:
        self.send_header(
            "Cache-Control", "no-store, no-cache, must-revalidate, max-age=0"
        )
        self.send_header("Pragma", "no-cache")
        self.send_header("Expires", "0")
        super().end_headers()

    def guess_type(self, path: str) -> str:
        suffix = Path(path).suffix.lower()
        if suffix in MIME_OVERRIDES:
            return MIME_OVERRIDES[suffix]
        guessed, _ = mimetypes.guess_type(path)
        return guessed or "application/octet-stream"


def create_server(directory: Path, port: int, host: str = "127.0.0.1") -> http.server.ThreadingHTTPServer:
    """Create a configured `ThreadingHTTPServer` serving `directory`."""
    handler = functools.partial(NoCacheWebHandler, directory=str(directory))
    return http.server.ThreadingHTTPServer((host, port), handler)


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(
        description="Serve a Flutter Web build directory with WASM/JS/JSON MIME types and no-cache headers."
    )
    parser.add_argument(
        "--port",
        type=int,
        default=8080,
        help="TCP port to bind (default: 8080).",
    )
    parser.add_argument(
        "--host",
        default="127.0.0.1",
        help="Host interface to bind (default: 127.0.0.1).",
    )
    parser.add_argument(
        "--dir",
        type=Path,
        default=Path("build/web"),
        help="Directory to serve (default: build/web).",
    )
    args = parser.parse_args(argv)

    serve_dir = args.dir.resolve()
    if not serve_dir.is_dir():
        print(f"Error: directory does not exist: {serve_dir}", file=sys.stderr)
        return 1

    server = create_server(serve_dir, args.port, host=args.host)
    print(f"Serving {serve_dir} at http://{args.host}:{args.port} (Ctrl+C to stop)")
    try:
        server.serve_forever()
    except KeyboardInterrupt:
        print("\nShutting down web server.")
    finally:
        server.server_close()
    return 0


if __name__ == "__main__":
    sys.exit(main())
