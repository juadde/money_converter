#!/usr/bin/env python3
"""Add the Kyrgyzstani som (KGS) to the rates.json made by ecb_to_json.py.

The ECB does not publish the som. Its official rate comes from the National
Bank of the Kyrgyz Republic (NBKR), whose daily XML gives the som value of
1 EUR. That feed only holds the current table, so the observations are kept
from one deployment to the next: they are read back from the rates.json that
is online (``--previous``) and stored under ``"nbkr"`` in the new file.

Each NBKR rate is dated the day it applies from (usually the next working
day). Every ECB day gets the NBKR rate in force on that day.

Usage:
    python3 tool/nbkr_to_json.py --rates public/rates.json \\
        --previous https://juadde.github.io/money_converter/rates.json
    python3 tool/nbkr_to_json.py --rates rates.json --input daily.xml
"""

import argparse
import json
import sys
import urllib.request
import xml.etree.ElementTree as ET

NBKR_URL = "https://www.nbkr.kg/XML/daily.xml"
CURRENCY = "KGS"
# Observations kept: a little more than the 90 days of the ECB feed.
MAX_OBSERVATIONS = 150


def parse(xml_bytes):
    """Return (ISO date, KGS for 1 EUR) from the NBKR daily XML."""
    root = ET.fromstring(xml_bytes)
    day, month, year = root.get("Date", "").split(".")
    date = f"{int(year):04d}-{int(month):02d}-{int(day):02d}"
    for currency in root.iter("Currency"):
        if currency.get("ISOCode") != "EUR":
            continue
        value = float(currency.findtext("Value", "").strip().replace(",", "."))
        nominal = float(currency.findtext("Nominal", "1").strip().replace(",", "."))
        if value > 0 and nominal > 0:
            return date, value / nominal
    raise ValueError("No EUR rate in the NBKR document")


def previous_observations(document):
    """Observations stored in an earlier rates.json, as {date: value}."""
    if not isinstance(document, dict):
        return {}
    entries = (document.get("nbkr") or {}).get(CURRENCY) or []
    observations = {}
    for entry in entries:
        if not isinstance(entry, dict):
            continue
        date, value = entry.get("date"), entry.get("perEuro")
        if isinstance(date, str) and isinstance(value, (int, float)) and value > 0:
            observations[date] = float(value)
    return observations


def rate_on(observations, date):
    """NBKR rate in force on [date]: the latest one dated on or before it."""
    best = None
    for day in sorted(observations):
        if day > date:
            break
        best = observations[day]
    return best


def merge(document, observations):
    """Put KGS in every day of [document] that has an NBKR rate in force."""
    kept = dict(sorted(observations.items())[-MAX_OBSERVATIONS:])
    days = document.get("days") or []
    for index, day in enumerate(days):
        value = rate_on(kept, day["date"])
        if value is None and index == 0 and kept:
            # First run: the only rate may be dated the next working day.
            value = kept[min(kept)]
        if value is not None:
            day["rates"][CURRENCY] = round(value, 4)
    document["nbkr"] = {
        CURRENCY: [{"date": date, "perEuro": value} for date, value in kept.items()],
    }
    return document


def _read(location):
    if location.startswith(("http://", "https://")):
        request = urllib.request.Request(location, headers={"User-Agent": "moneyconverter"})
        with urllib.request.urlopen(request, timeout=30) as response:
            return response.read()
    with open(location, "rb") as handle:
        return handle.read()


def main():
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("--rates", required=True, help="rates.json to complete, in place")
    parser.add_argument("--input", help="NBKR XML file or URL (default: the NBKR daily feed)")
    parser.add_argument("--previous", help="earlier rates.json (file or URL) holding the stored observations")
    args = parser.parse_args()

    with open(args.rates, encoding="utf-8") as handle:
        document = json.load(handle)

    observations = {}
    if args.previous:
        try:
            observations = previous_observations(json.loads(_read(args.previous)))
        except Exception as error:  # The first deployment has no earlier file.
            print(f"warning: no earlier observations ({error})", file=sys.stderr)

    try:
        date, value = parse(_read(args.input or NBKR_URL))
        observations[date] = value
        print(f"NBKR {date}: 1 EUR = {value} {CURRENCY}")
    except Exception as error:
        # The ECB rates are deployed anyway; KGS keeps its last known rates.
        print(f"warning: NBKR rate unavailable ({error})", file=sys.stderr)

    merge(document, observations)
    with open(args.rates, "w", encoding="utf-8") as handle:
        json.dump(document, handle, separators=(",", ":"))
    with_kgs = sum(1 for day in document.get("days", []) if CURRENCY in day["rates"])
    print(f"{CURRENCY} added to {with_kgs} of {len(document.get('days', []))} days")


if __name__ == "__main__":
    main()
