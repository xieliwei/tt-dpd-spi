#!/usr/bin/env python3
"""Rebuild docs/datasheet.pdf from docs/datasheet.md.

Requires: markdown-it-py (pip install markdown-it-py)
          Microsoft Edge or Chromium on the system PATH or default location.

Usage:  python docs/build_datasheet.py          (from repo root)
        python build_datasheet.py               (from docs/)
"""

import os
import subprocess
import sys
import tempfile
from pathlib import Path

try:
    from markdown_it import MarkdownIt
except ImportError:
    sys.exit("markdown-it-py is required: pip install markdown-it-py")

DOCS_DIR = Path(__file__).resolve().parent
MD_PATH = DOCS_DIR / "datasheet.md"
PDF_PATH = DOCS_DIR / "datasheet.pdf"

EDGE_CANDIDATES = [
    r"C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe",
    r"C:\Program Files\Microsoft\Edge\Application\msedge.exe",
    "msedge",
    "chromium",
    "google-chrome",
]

CSS = """\
body {
  font-family: "Segoe UI", system-ui, -apple-system, sans-serif;
  font-size: 11pt;
  line-height: 1.45;
  max-width: 52em;
  margin: 0 auto;
  padding: 2em;
  color: #222;
}
h1 { font-size: 1.6em; margin-top: 0.6em; }
h2 { font-size: 1.25em; margin-top: 1.4em; border-bottom: 1px solid #ccc; padding-bottom: 0.2em; }
h3 { font-size: 1.08em; margin-top: 1em; }
table { border-collapse: collapse; margin: 0.6em 0; font-size: 10pt; }
th, td { border: 1px solid #bbb; padding: 4px 8px; }
th { background: #f0f0f0; }
code { font-family: Consolas, "Courier New", monospace; font-size: 0.92em; background: #f4f4f4; padding: 1px 3px; border-radius: 2px; }
pre { background: #f6f6f6; padding: 0.8em; border-radius: 4px; overflow-x: auto; font-size: 0.88em; }
pre code { background: none; padding: 0; }
hr { border: none; border-top: 1px solid #ddd; margin: 1.5em 0; }
"""


def find_browser() -> str:
    for candidate in EDGE_CANDIDATES:
        if os.path.isfile(candidate):
            return candidate
        # Check PATH for bare names
        if not os.sep in candidate:
            from shutil import which
            found = which(candidate)
            if found:
                return found
    sys.exit(
        "Cannot find Edge or Chromium. Install Microsoft Edge or add chromium to PATH."
    )


def main():
    md_text = MD_PATH.read_text(encoding="utf-8")
    md = MarkdownIt("commonmark", {"html": True}).enable("table")
    html_body = md.render(md_text)
    html_doc = (
        "<!DOCTYPE html>\n<html><head>\n"
        '<meta charset="utf-8">\n'
        f"<style>{CSS}</style>\n"
        f"</head><body>\n{html_body}\n</body></html>"
    )

    browser = find_browser()
    with tempfile.NamedTemporaryFile(
        suffix=".html", delete=False, dir=DOCS_DIR, mode="w", encoding="utf-8"
    ) as tmp:
        tmp.write(html_doc)
        tmp_path = tmp.name

    try:
        cmd = [
            browser,
            "--headless",
            "--disable-gpu",
            "--no-sandbox",
            "--run-all-compositor-stages-before-draw",
            f"--print-to-pdf={PDF_PATH}",
            "--no-pdf-header-footer",
            tmp_path,
        ]
        result = subprocess.run(cmd, capture_output=True, timeout=30)
        if result.returncode != 0:
            stderr = result.stderr.decode(errors="replace")
            sys.exit(f"Browser exited {result.returncode}:\n{stderr}")
    finally:
        os.unlink(tmp_path)

    if not PDF_PATH.exists() or PDF_PATH.stat().st_size < 100:
        sys.exit(f"PDF not generated or too small: {PDF_PATH}")

    header = PDF_PATH.read_bytes()[:5]
    if header != b"%PDF-":
        sys.exit(f"Bad PDF header: {header!r}")

    size_kb = PDF_PATH.stat().st_size / 1024
    print(f"OK: {PDF_PATH}  ({size_kb:.0f} KB, header {header})")


if __name__ == "__main__":
    main()
