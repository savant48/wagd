"""Several addon clients in one raid. python tests/cases/raid-loot/run.py [part of a file name] ...
Each rs*.lua runs in its own process, side by side. FAIL marks a finding of the report, not a broken stand."""
import io
import subprocess
import sys
import tarfile
import tempfile
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

here = Path(__file__).resolve().parent
root = here.parents[2]
# 1.4.31, for the scenarios with S.client(name, class, true).
RELEASE = "b4b29f8"


def play(path):
    import os
    os.chdir(root)
    sys.path.insert(0, str(root / ".work" / "deps"))
    from lupa.lua51 import LuaRuntime
    stubs = (root / "tests" / "smoke.lua").read_text(encoding="utf-8").split("local F={}\nlocal addon=")[0]
    stand = (here / "stand.lua").read_text(encoding="utf-8")
    lua = LuaRuntime()
    lua.execute(stubs + "\nSTUB_FRAMES=frames\n")
    lua.execute(stand.replace("local addonName", "S.frames = STUB_FRAMES\nlocal addonName", 1))
    code = Path(path).read_text(encoding="utf-8")
    with tempfile.TemporaryDirectory() as old:
        if "S.release" in code:
            archive = subprocess.run(["git", "archive", RELEASE, "RaidManagerForever"], check=True, capture_output=True).stdout
            with tarfile.open(fileobj=io.BytesIO(archive)) as tar:
                tar.extractall(old)
            lua.execute(f"STAND.release=[[{Path(old).as_posix()}/RaidManagerForever]]")
        lua.execute("local S=STAND\n" + code)


if __name__ == "__main__":
    if sys.argv[1:2] == ["--one"]:
        play(sys.argv[2])
        sys.exit()
    names = sys.argv[1:]
    files = [f for f in sorted(here.glob("rs*.lua")) if not names or any(n in f.name for n in names)]

    def one(f):
        r = subprocess.run([sys.executable, __file__, "--one", str(f)], capture_output=True, text=True, encoding="utf-8")
        return f, r

    broken = 0
    with ThreadPoolExecutor(3) as pool:
        for f, r in pool.map(one, files):
            print(f"== {f.name}")
            print(r.stdout.rstrip())
            if r.returncode:
                broken += 1
                print("STAND ERROR\n" + r.stderr[-3000:])
    sys.exit(1 if broken else 0)
