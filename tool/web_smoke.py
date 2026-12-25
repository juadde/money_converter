#!/usr/bin/env python3
"""Opens a web build in headless Chrome, in each language of the app, and
checks that it starts: the app has put its own title on the page, and the
browser reports no error (a file missing, or something refused by the Content
Security Policy of tool/web_finalize.py).

Otherwise, a mistake in the policy or a change in the Flutter engine would give
a blank page, seen only once deployed. And a letter that the font of the build
lacks would be an empty box, in one language only: the engine asks Google for
another font, which the policy refuses.

Usage: python3 tool/web_smoke.py build/web --base /money_converter/ \\
           --rates rates.json [--languages en,fr] [--chrome google-chrome]
"""

import argparse
import functools
import http.server
import pathlib
import re
import shutil
import subprocess
import sys
import tempfile
import threading

CHROMES = ("google-chrome", "google-chrome-stable", "chromium", "chromium-browser")
LANGUAGES = "en,fr,de,es,it,pl,ro,lt"
# An amount long enough to show the thousands separators of each language.
CONVERSION = "?from=EUR&to=JPY&amount=1234567"


def title(html):
    match = re.search(r"<title>([^<]*)</title>", html)
    return match.group(1) if match else ""


def problems(dom, log, first_title):
    """What is wrong, from the DOM dumped by Chrome and its console log.
    `first_title` is the one of index.html, which the app replaces."""
    found = []
    if title(dom) in ("", first_title):
        found.append("the app did not put its title on the page: it did not start")
    for line in log.splitlines():
        # nbkr.json is optional: the app starts without it.
        if "CONSOLE" in line and "nbkr.json" not in line and re.search(
                r"Content Security Policy|Uncaught|Failed to load resource", line):
            found.append(line.strip())
    return found


class Handler(http.server.SimpleHTTPRequestHandler):
    def log_message(self, *args):
        pass


def open_page(chrome, profile, language, url):
    """(DOM, console log) of the page once loaded."""
    result = subprocess.run(
        [chrome, "--headless=new", "--no-sandbox", "--disable-dev-shm-usage",
         f"--user-data-dir={profile}", f"--lang={language}", f"--accept-lang={language}",
         "--enable-logging=stderr", "--window-size=1280,900",
         "--virtual-time-budget=20000", "--dump-dom", url],
        capture_output=True, text=True, timeout=180)
    return result.stdout, result.stderr


def main():
    parser = argparse.ArgumentParser(description="Opens a web build in headless Chrome")
    parser.add_argument("build", type=pathlib.Path)
    parser.add_argument("--base", required=True, help="address the build was made for (--base-href)")
    parser.add_argument("--rates", required=True, type=pathlib.Path)
    parser.add_argument("--languages", default=LANGUAGES)
    parser.add_argument("--chrome", default=next(filter(shutil.which, CHROMES), None))
    args = parser.parse_args()
    if not args.chrome:
        sys.exit("Chrome not found")

    first_title = title((args.build / "index.html").read_text(encoding="utf-8"))
    found, titles = [], {}
    with tempfile.TemporaryDirectory() as folder:
        root = pathlib.Path(folder)
        site = root / "site" / args.base.strip("/")
        shutil.copytree(args.build, site)
        shutil.copyfile(args.rates, site / "rates.json")
        server = http.server.ThreadingHTTPServer(
            ("127.0.0.1", 0), functools.partial(Handler, directory=str(root / "site")))
        threading.Thread(target=server.serve_forever, daemon=True).start()
        url = f"http://127.0.0.1:{server.server_port}{args.base}{CONVERSION}"
        for language in args.languages.split(","):
            dom, log = open_page(args.chrome, root / f"profile-{language}", language, url)
            titles[language] = title(dom)
            print(f"{language}: {titles[language]}")
            # One mistake repeats for every request: the first lines say it all.
            found += [f"{language}: {problem}" for problem in problems(dom, log, first_title)[:5]]
        server.shutdown()

    if not found and len(set(titles.values())) < len(titles):
        found.append("the same title in several languages: Chrome did not follow --lang")
    if found:
        sys.exit("\n".join(f"::error::{problem}" for problem in found))
    print("The web app starts in every language, without any refused request")


if __name__ == "__main__":
    main()
