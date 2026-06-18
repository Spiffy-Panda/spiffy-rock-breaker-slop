#!/usr/bin/env python3
"""Serve the Godot HTML5 export for local preview.

Serves ``build/web/`` (relative to the repo root) over HTTP with the
cross-origin-isolation headers Godot's web build wants. Anchors to the repo
root from this file's own location, so it runs correctly from any CWD.

Used by ``.claude/launch.json`` (the preview launcher) as the ``breaker-web``
server. Promoted to utils/ because the launch config depends on a stable path
(Rule 1). Build the export first (see plans/PLAN-bare-loop.md) or this serves
an empty directory.

Design notes (learned the hard way):
- ``ThreadingHTTPServer`` so concurrent asset fetches (js + wasm + pck) don't
  serialize behind one slow request.
- Per-request logging is OFF by default. When a parent (e.g. the preview
  harness) captures stderr through a pipe it doesn't drain, chatty logging
  fills the pipe buffer and the server blocks on ``write`` — looking "hung".
  Set ``SERVE_WEB_VERBOSE=1`` to re-enable request logs for debugging.

Usage:
    py utils/python/serve_web.py [port]   # default port 8060
"""
from __future__ import annotations

import os
import sys
from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path

REPO_ROOT = Path(__file__).resolve().parents[2]
WEB_DIR = REPO_ROOT / "build" / "web"
DEFAULT_PORT = 8060
VERBOSE = os.environ.get("SERVE_WEB_VERBOSE", "") not in ("", "0", "false")


class GodotWebHandler(SimpleHTTPRequestHandler):
    """Static handler that adds cross-origin isolation + no-cache headers."""

    protocol_version = "HTTP/1.1"  # keep-alive; faster for many small assets

    def end_headers(self) -> None:
        self.send_header("Cross-Origin-Opener-Policy", "same-origin")
        self.send_header("Cross-Origin-Embedder-Policy", "require-corp")
        self.send_header("Cache-Control", "no-store")
        super().end_headers()

    def log_message(self, fmt: str, *args) -> None:
        if VERBOSE:
            sys.stderr.write("[serve_web] " + (fmt % args) + "\n")
            sys.stderr.flush()


def main() -> int:
    port = int(sys.argv[1]) if len(sys.argv) > 1 else DEFAULT_PORT
    WEB_DIR.mkdir(parents=True, exist_ok=True)
    os.chdir(WEB_DIR)
    if not (WEB_DIR / "index.html").exists():
        sys.stderr.write(
            f"[serve_web] WARNING: {WEB_DIR / 'index.html'} not found - "
            "build the web export first.\n")
    httpd = ThreadingHTTPServer(("127.0.0.1", port), GodotWebHandler)
    httpd.daemon_threads = True
    sys.stderr.write(f"[serve_web] serving {WEB_DIR} at http://127.0.0.1:{port}\n")
    sys.stderr.flush()
    try:
        httpd.serve_forever()
    except KeyboardInterrupt:
        pass
    finally:
        httpd.server_close()
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
