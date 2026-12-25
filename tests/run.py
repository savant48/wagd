"""Run from this workspace with Python and lupa, or use lua5.1 tests/smoke.lua."""
import io
import os
import subprocess
import sys
import tarfile
import tempfile
from pathlib import Path

# The released 1.0.0, for the compatibility scenarios in live.lua.
RELEASE = "4fec41f"

root = Path(__file__).resolve().parents[1]
os.chdir(root)
sys.path.insert(0, str(root / ".work" / "deps"))
from lupa.lua51 import LuaRuntime

LuaRuntime().execute((root / "tests" / "smoke.lua").read_text(encoding="utf-8"))

stubs = (root / "tests" / "smoke.lua").read_text(encoding="utf-8").split("local function testForeverNames()")[0]
with tempfile.TemporaryDirectory() as old:
    archive = subprocess.run(["git", "archive", RELEASE, "RaidManagerForever"],
                             check=True, capture_output=True).stdout
    with tarfile.open(fileobj=io.BytesIO(archive)) as tar:
        tar.extractall(old)
    release = f"OLD_ADDON=[[{Path(old).as_posix()}/RaidManagerForever]]\n"
    LuaRuntime().execute(release + stubs + (root / "tests" / "live.lua").read_text(encoding="utf-8"))
LuaRuntime().execute(stubs + (root / "tests" / "nodev.lua").read_text(encoding="utf-8"))
LuaRuntime().execute(stubs + (root / "tests" / "flb.lua").read_text(encoding="utf-8"))
LuaRuntime().execute(stubs + (root / "tests" / "commands.lua").read_text(encoding="utf-8"))
