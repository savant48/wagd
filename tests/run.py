"""Run from this workspace with Python and lupa, or use lua5.1 tests/smoke.lua."""
import os
import sys
from pathlib import Path

root = Path(__file__).resolve().parents[1]
os.chdir(root)
sys.path.insert(0, str(root / ".work" / "deps"))
from lupa.lua51 import LuaRuntime

LuaRuntime().execute((root / "tests" / "smoke.lua").read_text(encoding="utf-8"))

stubs = (root / "tests" / "smoke.lua").read_text(encoding="utf-8").split("local function testForeverNames()")[0]
LuaRuntime().execute(stubs + (root / "tests" / "live.lua").read_text(encoding="utf-8"))
LuaRuntime().execute(stubs + (root / "tests" / "nodev.lua").read_text(encoding="utf-8"))
LuaRuntime().execute(stubs + (root / "tests" / "flb.lua").read_text(encoding="utf-8"))
LuaRuntime().execute(stubs + (root / "tests" / "commands.lua").read_text(encoding="utf-8"))
