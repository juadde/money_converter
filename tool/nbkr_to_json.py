#!/usr/bin/env python3
"""Write nbkr.json: the Kyrgyzstani som (KGS) value of 1 EUR, day by day.

The ECB does not publish the som. Its official rate comes from the National
Bank of the Kyrgyz Republic (NBKR):
- dailyeng.xls, the history of its daily rates (one sheet per year, EUR
  since 2012, a rate for every calendar day), gives the last months;
- daily.xml, its current table, gives the newest rate, in case the Excel
  file is updated later.

Each NBKR rate is dated the day it applies from. The file has the same
layout as rates.json, which the app completes with it:

    {"source": "NBKR", "days": [{"date": "2026-11-14", "rates": {"KGS": 96.69}}]}

When the NBKR does not answer at all, no file is written and the command
still succeeds: the ECB rates are deployed anyway.

Usage:
    python3 tool/nbkr_to_json.py --output public/nbkr.json
    python3 tool/nbkr_to_json.py --xml daily.xml --no-xls --output nbkr.json

Reading the Excel file needs xlrd (tool/requirements.txt).
"""

import argparse
import datetime
import json
import re
import sys
import urllib.request
import xml.etree.ElementTree as ET

XLS_URL = "https://www.nbkr.kg/EXCEL/dailyeng.xls"
XML_URL = "https://www.nbkr.kg/XML/daily.xml"
CURRENCY = "KGS"
# Calendar days kept before the newest rate: a little more than the 90 days
# of the ECB feed.
MAX_DAYS = 100


def _number(value):
    if isinstance(value, (int, float)):
        return float(value)
    text = str(value).strip().replace(" ", "").replace(" ", "").replace(",", ".")
    return float(text) if text else None


def _date(value):
    if isinstance(value, datetime.datetime):
        return value.date()
    if isinstance(value, datetime.date):
        return value
    text = str(value).strip()
    for pattern in ("%d.%m.%Y", "%d/%m/%Y", "%Y-%m-%d", "%d.%m.%y"):
        try:
            return datetime.datetime.strptime(text, pattern).date()
        except ValueError:
            pass
    return None


def parse_xml(xml_bytes):
    """Return (date, KGS for 1 EUR) from the NBKR daily XML."""
    root = ET.fromstring(xml_bytes)
    date = _date(root.get("Date", ""))
    if date is None:
        raise ValueError("No date in the NBKR document")
    for currency in root.iter("Currency"):
        if currency.get("ISOCode") != "EUR":
            continue
        value = _number(currency.findtext("Value", ""))
        nominal = _number(currency.findtext("Nominal", "1")) or 1.0
        if value and value > 0 and nominal > 0:
            return date, value / nominal
    raise ValueError("No EUR rate in the NBKR document")


def parse_rows(rows):
    """{date: KGS for 1 EUR} from the rows of the history sheet.

    The header row is the one with an "EUR" cell; the dates are in the first
    column whose cells read as dates.
    """
    rows = [list(row) for row in rows]
    for index, row in enumerate(rows):
        eur = next((i for i, cell in enumerate(row)
                    if re.search(r"\bEUR\b", str(cell).upper())), None)
        if eur is None:
            continue
        data = rows[index + 1:]
        width = max((len(r) for r in data), default=0)
        date_column = next((c for c in range(width)
                            if any(c < len(r) and _date(r[c]) for r in data[:20])), None)
        if date_column is None:
            continue
        rates = {}
        for r in data:
            if max(date_column, eur) >= len(r):
                continue
            date = _date(r[date_column])
            try:
                value = _number(r[eur])
            except ValueError:
                continue
            if date and value and value > 0:
                rates[date] = value
        if rates:
            return rates
    raise ValueError("No EUR column in the NBKR history")


def parse_sheets(sheets):
    """{date: KGS for 1 EUR} from every sheet (one per year; the first
    years have no EUR column)."""
    rates = {}
    for rows in sheets:
        try:
            rates.update(parse_rows(rows))
        except ValueError:
            continue
    if not rates:
        raise ValueError("No EUR column in the NBKR history")
    return rates


def read_xls(xls_bytes):
    """Rates of the Excel history, read with xlrd (dates as datetime.date)."""
    import xlrd  # Only needed for the Excel file.

    book = xlrd.open_workbook(file_contents=xls_bytes)
    sheets = []
    for sheet in book.sheets():
        rows = []
        for r in range(sheet.nrows):
            row = []
            for cell in sheet.row(r):
                if cell.ctype == xlrd.XL_CELL_DATE:
                    row.append(xlrd.xldate_as_datetime(cell.value, book.datemode).date())
                else:
                    row.append(cell.value)
            rows.append(row)
        sheets.append(rows)
    return parse_sheets(sheets)


def document(rates):
    """nbkr.json content: the last MAX_DAYS days, newest first."""
    newest = max(rates)
    oldest = newest - datetime.timedelta(days=MAX_DAYS)
    days = [
        {"date": date.isoformat(), "rates": {CURRENCY: round(value, 4)}}
        for date, value in sorted(rates.items(), reverse=True)
        if date >= oldest
    ]
    return {"source": "NBKR", "days": days}


def _read(location):
    if location.startswith(("http://", "https://")):
        request = urllib.request.Request(location, headers={"User-Agent": "moneyconverter"})
        with urllib.request.urlopen(request, timeout=60) as response:
            return response.read()
    with open(location, "rb") as handle:
        return handle.read()


def main():
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("--output", required=True, help="JSON file to write")
    parser.add_argument("--xls", default=XLS_URL, help="history, file or URL (default: NBKR)")
    parser.add_argument("--xml", default=XML_URL, help="current table, file or URL (default: NBKR)")
    parser.add_argument("--no-xls", action="store_true", help="only the current table")
    args = parser.parse_args()

    rates = {}
    if not args.no_xls:
        try:
            history = read_xls(_read(args.xls))
            rates.update(history)
            print(f"NBKR history: {len(history)} days, {min(history)} to {max(history)}")
        except Exception as error:
            print(f"::warning::NBKR history unavailable ({error})")
    try:
        date, value = parse_xml(_read(args.xml))
        rates[date] = value
    except Exception as error:
        print(f"::warning::NBKR current rate unavailable ({error})")

    if not rates:
        print(f"::warning::No NBKR rate: {args.output} not written, {CURRENCY} is missing today.")
        return
    content = document(rates)
    with open(args.output, "w", encoding="utf-8") as handle:
        json.dump(content, handle, separators=(",", ":"))
    days = content["days"]
    print(f"{len(days)} days written to {args.output} "
          f"(latest: {days[0]['date']}, 1 EUR = {days[0]['rates'][CURRENCY]} {CURRENCY})")


if __name__ == "__main__":
    main()
