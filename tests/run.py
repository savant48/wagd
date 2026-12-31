"""Run from this workspace with Python and lupa, or use lua5.1 tests/smoke.lua."""
import io
import os
import subprocess
import sys
import tarfile
import tempfile
from pathlib import Path

# The released 1.0.0, 1.0.9 and 1.4.19, for the compatibility scenarios in live.lua.
RELEASES = {"OLD_ADDON": "4fec41f", "LAST_ADDON": "0373179", "RELEASED_ADDON": "dfc1db8"}

root = Path(__file__).resolve().parents[1]
os.chdir(root)
sys.path.insert(0, str(root / ".work" / "deps"))
from lupa.lua51 import LuaRuntime

LuaRuntime().execute((root / "tests" / "smoke.lua").read_text(encoding="utf-8"))

stubs = (root / "tests" / "smoke.lua").read_text(encoding="utf-8").split("local function testForeverNames()")[0]
live = (root / "tests" / "live.lua").read_text(encoding="utf-8")
# Clients and time of live.lua, without its scenarios.
LIVE_STUBS = (live.split("local a=client(names.raid1)")[0]
    + "local function tick(seconds)" + live.split("local function tick(seconds)", 1)[1].split("\ntick(12)")[0] + "\n")
with tempfile.TemporaryDirectory() as old:
    release = ""
    for name, commit in RELEASES.items():
        archive = subprocess.run(["git", "archive", commit, "RaidManagerForever"],
                                 check=True, capture_output=True).stdout
        with tarfile.open(fileobj=io.BytesIO(archive)) as tar:
            tar.extractall(Path(old) / commit)
        release += f"{name}=[[{Path(old).as_posix()}/{commit}/RaidManagerForever]]\n"
    LuaRuntime().execute(release + stubs + (root / "tests" / "live.lua").read_text(encoding="utf-8"))
    LuaRuntime().execute(release + stubs + LIVE_STUBS + (root / "tests" / "offline.lua").read_text(encoding="utf-8"))
    LuaRuntime().execute(release + stubs + LIVE_STUBS + (root / "tests" / "restore.lua").read_text(encoding="utf-8"))
    LuaRuntime().execute(release + stubs + (root / "tests" / "loot.lua").read_text(encoding="utf-8"))
LuaRuntime().execute(stubs + (root / "tests" / "teams.lua").read_text(encoding="utf-8"))
LuaRuntime().execute(stubs + (root / "tests" / "nodev.lua").read_text(encoding="utf-8"))
LuaRuntime().execute(stubs + (root / "tests" / "commands.lua").read_text(encoding="utf-8"))
LuaRuntime().execute(stubs + (root / "tests" / "debuglog.lua").read_text(encoding="utf-8"))
LuaRuntime().execute(stubs + (root / "tests" / "summon.lua").read_text(encoding="utf-8"))
LuaRuntime().execute(stubs + (root / "tests" / "food.lua").read_text(encoding="utf-8"))
LuaRuntime().execute(stubs + (root / "tests" / "quick.lua").read_text(encoding="utf-8"))
LuaRuntime().execute(stubs + (root / "tests" / "rolls.lua").read_text(encoding="utf-8"))
for mode in ("built", "open early", "clicked in a fight", "asked in a fight", "fight ends", "broken part"):
    LuaRuntime().execute(f"MODE=[[{mode}]]\n" + stubs + (root / "tests" / "warm.lua").read_text(encoding="utf-8"))
for mode in ([f"cut table {n}" for n in (3, 12, 30, 55, 70, 78, 84, 88, 92, 95)] + [f"cut bonus {n}" for n in (5, 40, 90)] + [f"cut history {n}" for n in (5, 50, 95)]
             + ["fight", "fight, closed", "fight ends", "small"]):
    LuaRuntime().execute(f"MODE=[[{mode}]]\n" + stubs + (root / "tests" / "window.lua").read_text(encoding="utf-8"))
print("windows cut short at 16 places: nothing left on the screen, whole at the next click OK")
subprocess.run([sys.executable, str(root / "tests" / "debuglog_tool.py")], check=True)
