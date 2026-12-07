#!/usr/bin/env python3
"""Dependency-free static-site checks for AUREVANT."""
from html.parser import HTMLParser
from pathlib import Path
from urllib.parse import urlsplit
import sys

ROOT = Path(__file__).resolve().parents[1]
ERRORS = []

class Page(HTMLParser):
    def __init__(self, path):
        super().__init__(convert_charrefs=True)
        self.path = path
        self.ids = set()
        self.links = []
        self.title_text = ""
        self.has_viewport = False
        self.has_h1 = False
        self.label_for = set()
        self.input_ids = set()
        self.aria_label_ids = set()
        self.in_title = False

    def handle_starttag(self, tag, attrs):
        a = dict(attrs)
        if tag == "title":
            self.in_title = True
        if tag == "h1":
            self.has_h1 = True
        if tag == "meta" and a.get("name", "").lower() == "viewport":
            self.has_viewport = True
        if a.get("id"):
            if a["id"] in self.ids:
                ERRORS.append(f"{self.path}: duplicate id {a['id']}")
            self.ids.add(a["id"])
        if tag == "label" and a.get("for"):
            self.label_for.add(a["for"])
        if tag in ("input", "select", "textarea") and a.get("id"):
            self.input_ids.add(a["id"])
            if a.get("aria-label"):
                self.aria_label_ids.add(a["id"])
        if tag == "img" and "alt" not in a:
            ERRORS.append(f"{self.path}: image missing alt attribute")
        for key in ("href", "src"):
            if a.get(key):
                self.links.append(a[key])

    def handle_endtag(self, tag):
        if tag == "title":
            self.in_title = False

    def handle_data(self, data):
        if self.in_title:
            self.title_text += data.strip()

pages = sorted(ROOT.glob("*.html"))
if not pages:
    ERRORS.append("No HTML pages found.")
parsed = {}
for path in pages:
    p = Page(path.relative_to(ROOT))
    try:
        p.feed(path.read_text(encoding="utf-8"))
    except Exception as exc:
        ERRORS.append(f"{path.name}: HTML parser error: {exc}")
        continue
    parsed[path.name] = p
    if not p.title_text:
        ERRORS.append(f"{path.name}: missing or empty title")
    if not p.has_viewport:
        ERRORS.append(f"{path.name}: missing responsive viewport meta")
    if not p.has_h1:
        ERRORS.append(f"{path.name}: missing primary h1")
    for field in p.input_ids - p.label_for - p.aria_label_ids:
        ERRORS.append(f"{path.name}: form control id '{field}' has no accessible label")

for name, page in parsed.items():
    for raw in page.links:
        u = urlsplit(raw)
        if u.scheme or u.netloc or raw.startswith(("#", "data:", "javascript:")):
            continue
        relative_path = u.path.lstrip("/")
        if u.path == "/":
            relative_path = "index.html"
        target = (ROOT / relative_path).resolve() if relative_path else (ROOT / name).resolve()
        if not str(target).startswith(str(ROOT.resolve())):
            ERRORS.append(f"{name}: path escapes site root: {raw}")
            continue
        if u.path and not target.exists():
            ERRORS.append(f"{name}: broken local link/resource: {raw}")
            continue
        if u.fragment and target.is_file() and target.suffix == ".html" and target.name in parsed:
            if u.fragment not in parsed[target.name].ids:
                ERRORS.append(f"{name}: missing fragment #{u.fragment} in {target.name}")

if ERRORS:
    print(chr(10).join("ERROR: " + e for e in ERRORS))
    sys.exit(1)
print(f"PASS: {len(parsed)} HTML pages checked for titles, viewport, h1, labels, duplicate IDs, images and local links.")
