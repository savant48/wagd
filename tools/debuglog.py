"""Reads debug logs of RaidManagerForever and prints one timeline.

    python tools/debuglog.py FILE [FILE ...] [--from "12-30 18:40"] [--to "12-30 19:00"]
                             [--grep TEXT] [--code LOOT,TRADE] [--tz +2]

FILE is the saved file of a character (WTF/Account/<account>/<server>/<character>/SavedVariables/
RaidManagerForever.lua) or a text copied from the Debug Log window. Several files, one per player,
are merged by server time and every line names its player. Times are UTC unless --tz is given.
The file is parsed, never run. How to read the lines: docs/DEBUG-LOG.md.
"""
import argparse
import re
import sys
from datetime import datetime, timedelta, timezone
from pathlib import Path

ESCAPES = {"n": "\n", "r": "\r", "t": "\t"}
SAVED = re.compile(r'^\s*(?:\[\d+\]\s*=\s*)?"((?:[^"\\]|\\.)*)"')
COPIED = re.compile(r"^(\d\d)-(\d\d) (\d\d):(\d\d):(\d\d)\.(\d)  (.*)$")


def unescape(text):
    return re.sub(r"\\(\d{1,3}|.)", lambda m: chr(int(m[1])) if m[1].isdigit() else ESCAPES.get(m[1], m[1]), text)


def read(path):
    """Rows (time, order, player, fields) of one file."""
    text = Path(path).read_text(encoding="utf-8-sig", errors="replace")
    rows, player = [], Path(path).stem
    if "RaidManagerForeverLog" in text:
        body = text.split("RaidManagerForeverLog", 1)[1]
        for line in body.splitlines()[1:]:
            if line.startswith("}"):
                break
            found = SAVED.match(line)
            fields = unescape(found[1]).split("|") if found else []
            if len(fields) > 1 and fields[0].isdigit():
                rows.append([int(fields[0]), fields[1:]])
    else:
        named = re.search(r"^Player: (.+?)  Addon: ", text, re.M)
        player = named[1] if named else player
        year = datetime.now(timezone.utc).year
        for line in text.splitlines():
            found = COPIED.match(line.rstrip())
            if not found:
                continue
            month, day, hour, minute, second, tenth = map(int, found.groups()[:6])
            moment = datetime(year, month, day, hour, minute, second, tzinfo=timezone.utc)
            # The text has no year: a December log may be read in January.
            if moment > datetime.now(timezone.utc) + timedelta(days=2):
                moment = moment.replace(year=year - 1)
            rows.append([int(moment.timestamp()) * 10 + tenth, found[7].split("  ")])
    for _, fields in rows:
        if fields[0] == "START" and len(fields) > 2:
            player = fields[2]
    return [(at, i, player, fields) for i, (at, fields) in enumerate(sorted(rows, key=lambda r: r[0]))]


def main():
    cli = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    cli.add_argument("files", nargs="+")
    cli.add_argument("--from", dest="start", default="", help='"MM-DD HH:MM", in the printed time zone')
    cli.add_argument("--to", dest="end", default="")
    cli.add_argument("--grep", default="")
    cli.add_argument("--code", default="", help="codes separated by commas: LOOT,TRADE,WATER")
    cli.add_argument("--tz", type=float, default=0, help="hours from UTC, e.g. 2")
    options = cli.parse_args()
    if hasattr(sys.stdout, "reconfigure"):
        sys.stdout.reconfigure(encoding="utf-8")

    rows = [row for file in options.files for row in read(file)]
    if not rows:
        sys.exit("No debug log lines in these files. The saved file with the log lies in the folder of the character.")
    rows.sort(key=lambda row: (row[0], row[1]))
    zone = timezone(timedelta(hours=options.tz))
    codes = {c.strip().upper() for c in options.code.split(",") if c.strip()}
    several = len({row[2] for row in rows}) > 1
    width = max(len(row[2]) for row in rows)
    for at, _, player, fields in rows:
        shown = datetime.fromtimestamp(at // 10, zone).strftime("%m-%d %H:%M:%S") + f".{at % 10}"
        line = f"{fields[0]:<7} " + "  ".join(fields[1:])
        if options.start and shown < options.start or options.end and shown[:len(options.end)] > options.end:
            continue
        if codes and fields[0].rstrip("*") not in codes or options.grep.lower() not in line.lower():
            continue
        print(shown + ("  " + player.ljust(width) if several else "") + "  " + line)


if __name__ == "__main__":
    main()
