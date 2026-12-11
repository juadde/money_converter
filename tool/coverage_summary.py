#!/usr/bin/env python3
"""Markdown summary of the Dart test coverage, from the lcov file written by
`flutter test --coverage`. The pipeline appends it to the job summary.

    python3 tool/coverage_summary.py coverage/lcov.info
"""

import argparse
import pathlib


def parse(text):
    """{source file: (lines found, lines hit)} from lcov records."""
    files = {}
    name = None
    found = hit = 0
    for line in text.splitlines():
        if line.startswith("SF:"):
            name, found, hit = line[3:], 0, 0
        elif line.startswith("LF:"):
            found = int(line[3:])
        elif line.startswith("LH:"):
            hit = int(line[3:])
        elif line == "end_of_record" and name is not None:
            files[name] = (found, hit)
            name = None
    return files


def percent(found, hit):
    return 100.0 if found == 0 else 100.0 * hit / found


def summary(files):
    found = sum(f for f, _ in files.values())
    hit = sum(h for _, h in files.values())
    lines = [
        f"### Test coverage: {percent(found, hit):.1f} % ({hit}/{found} lines)",
        "",
        "| File | Lines | Coverage |",
        "| --- | ---: | ---: |",
    ]
    # Least covered first: that is where tests are missing.
    for name, (f, h) in sorted(files.items(), key=lambda e: (percent(*e[1]), e[0])):
        lines.append(f"| `{name}` | {h}/{f} | {percent(f, h):.0f} % |")
    return "\n".join(lines) + "\n"


def main():
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("lcov", type=pathlib.Path)
    args = parser.parse_args()
    print(summary(parse(args.lcov.read_text(encoding="utf-8"))), end="")


if __name__ == "__main__":
    main()
