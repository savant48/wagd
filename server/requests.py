"""Work with feature requests on the home server, over SSH or on the server itself.
The admin password is not used.

python server/requests.py list                 all requests
python server/requests.py show ID              one request; screenshots go to .work/requests/ID/
python server/requests.py status ID STATUS     New, InProgress, Done, Released or Rejected
python server/requests.py release              every Done request becomes Released
"""
import json
import os
import re
import subprocess
import sys
import urllib.request
from pathlib import Path

SERVER = "server"
DIR = "/home/server/docker/rmf-requests"
LOCAL = os.name != "nt" and Path(DIR).is_dir()
SITE = "http://127.0.0.1:8090" if LOCAL else "http://192.168.50.181:8090"
STATUSES = ("New", "InProgress", "Done", "Released", "Rejected")
OUT = Path(__file__).resolve().parents[1] / ".work" / "requests"


def remote(command, data=None):
    shell = ["sh", "-c"] if LOCAL else ["ssh", "-o", "BatchMode=yes", "-o", "ConnectTimeout=10", SERVER]
    run = subprocess.run(shell + [f"cd {DIR} && {command}"], input=data, capture_output=True, timeout=180)
    if run.returncode:
        sys.exit(run.stderr.decode("utf-8", "replace").strip() or f"ssh failed: {run.returncode}")
    return run.stdout


def sql(query):
    out = remote("docker compose exec -T db psql -U rmf -d rmf -At -q -v ON_ERROR_STOP=1",
                 query.encode("utf-8"))
    return out.decode("utf-8").strip()


def requests(where="true"):
    return json.loads(sql(
        'select coalesce(json_agg(t order by t.id), \'[]\') from (select r."Id" id, r."Status" status,'
        ' r."CreatedAt" created, r."Title" title, r."Description" description,'
        ' (select coalesce(json_agg(s."StoredName" order by s."Id"), \'[]\') from "Screenshots" s'
        f' where s."FeatureRequestId" = r."Id") files from "Requests" r where {where}) t;'))


def main(args):
    sys.stdout.reconfigure(encoding="utf-8")
    command = args[0] if args else "list"
    if command == "list":
        with urllib.request.urlopen(SITE + "/health", timeout=10) as reply:
            print("site:", reply.read().decode())
        for r in requests():
            print(f'#{r["id"]}  {r["status"]:<10}  {r["created"][:16]}  files={len(r["files"])}  {r["title"]}')
    elif command == "show":
        found = requests(f'r."Id" = {int(args[1])}')
        if not found:
            sys.exit("No such request")
        r = found[0]
        folder = OUT / str(r["id"])
        paths = []
        for name in r.pop("files"):
            if not re.fullmatch(r"[\w-]+\.(png|jpg|jpeg|webp)", name):
                sys.exit(f"Unexpected file name: {name!r}")
            folder.mkdir(parents=True, exist_ok=True)
            (folder / name).write_bytes(remote(f"docker compose exec -T web cat /data/uploads/{name}"))
            paths.append(str(folder / name))
        print(json.dumps({**r, "screenshots": paths}, ensure_ascii=False, indent=2))
    elif command == "status":
        number, status = int(args[1]), args[2]
        if status not in STATUSES:
            sys.exit("Status must be one of " + ", ".join(STATUSES))
        done = sql(f'update "Requests" set "Status" = \'{status}\' where "Id" = {number} returning "Id";')
        print(f"#{number} -> {status}" if done else "No such request")
    elif command == "release":
        done = sql('update "Requests" set "Status" = \'Released\' where "Status" = \'Done\' returning "Id";')
        print("Released:", ", ".join("#" + n for n in done.split()) or "nothing")
    else:
        sys.exit(__doc__)


if __name__ == "__main__":
    main(sys.argv[1:])
