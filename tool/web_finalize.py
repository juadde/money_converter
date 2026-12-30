#!/usr/bin/env python3
"""Locks a web build to its own site with a Content Security Policy.

By default a Flutter web app downloads its engine (CanvasKit) and its Roboto
font from Google, which gives Google the IP address of every visitor. Built
with `--no-web-resources-cdn`, it carries both. This script checks that it
does, then adds to index.html a policy with which the browser refuses anything
that does not come from the site itself (scripts, fonts, connections).

Done on the build, not in web/index.html: `flutter run` needs inline scripts
that the policy forbids.

Usage: python3 tool/web_finalize.py build/web
"""

import argparse
import json
import pathlib
import sys

# 'wasm-unsafe-eval': CanvasKit is WebAssembly. Inline styles: the Flutter
# engine sets some on the elements it creates.
POLICY = "; ".join([
    "default-src 'self'",
    "script-src 'self' 'wasm-unsafe-eval'",
    "style-src 'self' 'unsafe-inline'",
    "img-src 'self' data: blob:",
    "font-src 'self' data:",
    "connect-src 'self'",
    "worker-src 'self' blob:",
    "object-src 'none'",
    "base-uri 'self'",
    "form-action 'none'",
])
CHARSET = '<meta charset="UTF-8">'


def check_local(bootstrap, font_manifest):
    """Fails when the engine or the font would come from Google."""
    if '"useLocalCanvasKit":true' not in bootstrap:
        sys.exit("CanvasKit comes from a CDN: build with --no-web-resources-cdn")
    if not any(family["family"] == "Roboto" for family in json.loads(font_manifest)):
        sys.exit("Roboto is not in the build: the engine would download it from Google")


def with_policy(html):
    """index.html with the policy, right after the charset (it only applies to
    what follows it)."""
    if "Content-Security-Policy" in html:
        return html
    if html.count(CHARSET) != 1:
        sys.exit(f"{CHARSET} not found once in index.html")
    return html.replace(
        CHARSET, f'{CHARSET}\n  <meta http-equiv="Content-Security-Policy" content="{POLICY}">')


def main():
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("build", type=pathlib.Path)
    args = parser.parse_args()
    check_local((args.build / "flutter_bootstrap.js").read_text(encoding="utf-8"),
                (args.build / "assets/FontManifest.json").read_text(encoding="utf-8"))
    index = args.build / "index.html"
    index.write_text(with_policy(index.read_text(encoding="utf-8")), encoding="utf-8")
    print(f"{args.build}: engine and font local, Content Security Policy set")


if __name__ == "__main__":
    main()
