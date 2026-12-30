"""tools/debuglog.py: the saved file, the copied text, two players in one timeline. Run by tests/run.py."""
import subprocess
import sys
import tempfile
import time
from pathlib import Path

root = Path(__file__).resolve().parents[1]
SAVED = '''RaidManagerForeverLog = {
	["v"] = 1,
	["main"] = {
		"17986500021|LOOT|given|Анна \\"A\\" Reed|18814#1", -- [1]
		"17986500001|START|login|Lyra Frostweave|v1.4.49", -- [2]
		["at"] = 1,
	},
	["net"] = {
		"17986500011|IN|SYNC_DATA|Zed Arcane|10B", -- [1]
		["at"] = 1,
	},
}
OTHER = { "17986500099|SECRET|must not be read" }
'''


START = int(time.time()) - 600
SAVED = SAVED.replace("1798650000", str(START)).replace("1798650001", str(START + 1)).replace("1798650002", str(START + 2))


def run(*args):
    return subprocess.run([sys.executable, str(root / "tools" / "debuglog.py"), *args], capture_output=True, encoding="utf-8")


with tempfile.TemporaryDirectory() as folder:
    a, b = Path(folder) / "a.lua", Path(folder) / "b.txt"
    a.write_text(SAVED, encoding="utf-8")
    from datetime import datetime, timezone
    at = datetime.fromtimestamp(START + 1, timezone.utc).strftime("%m-%d %H:%M:%S")
    b.write_text(f"=== RaidManagerForever Debug Log ===\nPlayer: Zed Arcane  Addon: 1.4.49  Client: 1\n\n{at}.5  TRADE  open  Lyra Frostweave\n",
                 encoding="utf-8")
    lines = run(str(a)).stdout.splitlines()
    assert len(lines) == 3 and "START" in lines[0] and "SYNC_DATA" in lines[1] and 'Анна "A" Reed' in lines[2], lines
    both = run(str(a), str(b)).stdout.splitlines()
    assert len(both) == 4 and "Zed Arcane" in both[2] and "TRADE" in both[2] and "Lyra Frostweave" in both[0], both
    assert len(run(str(a), str(b), "--code", "loot,trade").stdout.splitlines()) == 2
    assert len(run(str(a), "--grep", "zed").stdout.splitlines()) == 1
    b.write_text("nothing", encoding="utf-8")
    assert run(str(b)).returncode == 1
print("debug log reader: saved file, copied text, merge and filters OK")
