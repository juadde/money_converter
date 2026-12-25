#!/usr/bin/env python3
"""Opens a web build in headless Chrome and checks that it starts: the
Flutter view is on the page, and the browser reports no error (a file missing,
or something refused by the Content Security Policy of tool/web_finalize.py).

A small policy mistake or a change in the Flutter engine would otherwise give
a blank page, seen only once deployed.

Usage: python3 tool/web_smoke.py build/web --base /money_converter/ \\
           --rates rates.json [--chrome google-chrome] [--screenshot page.png]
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


def problems(dom, log):
    """What is wrong, from the DOM dumped by Chrome and its console log."""
    found = []
    if not re.search(r"<(flutter-view|flt-glass-pane)\b", dom):
        found.append("the Flutter view is not on the page: the app did not start")
    for line in log.splitlines():
        # nbkr.json is optional: the app starts without it.
        if "CONSOLE" in line and "nbkr.json" not in line and re.search(
                r"Content Security Policy|Uncaught|Failed to load resource", line):
            found.append(line.strip())
    return found


class Handler(http.server.SimpleHTTPRequestHandler):
    def log_message(self, *args):
        pass


def main():
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("build", type=pathlib.Path)
    parser.add_argument("--base", required=True, help="address the build was made for (--base-href)")
    parser.add_argument("--rates", required=True, type=pathlib.Path)
    parser.add_argument("--chrome", default=next(filter(shutil.which, CHROMES), None))
    parser.add_argument("--screenshot", type=pathlib.Path)
    args = parser.parse_args()
    if not args.chrome:
        sys.exit("Chrome not found")

    with tempfile.TemporaryDirectory() as folder:
        root = pathlib.Path(folder)
        site = root / "site" / args.base.strip("/")
        shutil.copytree(args.build, site)
        shutil.copyfile(args.rates, site / "rates.json")
        server = http.server.ThreadingHTTPServer(
            ("127.0.0.1", 0), functools.partial(Handler, directory=str(root / "site")))
        threading.Thread(target=server.serve_forever, daemon=True).start()
        command = [args.chrome, "--headless=new", "--no-sandbox", "--disable-dev-shm-usage",
                   f"--user-data-dir={root / 'profile'}", "--enable-logging=stderr",
                   "--window-size=1280,900", "--virtual-time-budget=20000"]
        if args.screenshot:
            command.append(f"--screenshot={args.screenshot.resolve()}")
        result = subprocess.run(
            [*command, "--dump-dom", f"http://127.0.0.1:{server.server_port}{args.base}"],
            capture_output=True, text=True, timeout=180)
        server.shutdown()

    found = problems(result.stdout, result.stderr)
    if found:
        # One mistake repeats for every request: the first lines say it all.
        sys.exit("\n".join(f"::error::{problem}" for problem in found[:10]))
    print("The web app starts, without any refused request")


if __name__ == "__main__":
    main()
