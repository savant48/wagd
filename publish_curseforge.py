"""Build the release ZIP and upload it to CurseForge.

CF_API_KEY holds the author's token. --dry-run builds the ZIP and prints what
would be sent, without the token and without the network.
"""

import json
import os
import sys
import uuid
from pathlib import Path
from urllib.error import HTTPError, URLError
from urllib.request import Request, urlopen

from pack_curseforge import build_archive


API = os.environ.get("CF_API_URL", "https://wow.curseforge.com/api")
PROJECT = 1900939


def interface_version(toc: str) -> str:
    """16001 in the TOC is game version 1.60.1."""
    number = next(line.partition(":")[2] for line in toc.splitlines() if line.startswith("## Interface:"))
    number = int(number.split(",")[0])
    return f"{number // 10000}.{number // 100 % 100}.{number % 100}"


def changes(log: str, version: str) -> str:
    """The lines under this version's heading."""
    lines = log.splitlines()
    if f"## {version}" not in lines:
        raise ValueError(f"CHANGELOG.en.md has no section for {version}")
    body = []
    for line in lines[lines.index(f"## {version}") + 1:]:
        if line.startswith("## "):
            break
        body.append(line)
    return "\n".join(body).strip()


def send(path: str, token: str, data: bytes = None, content: str = None):
    headers = {"X-Api-Token": token, "User-Agent": "RaidManagerForever-publish"}
    if content:
        headers["Content-Type"] = content
    try:
        with urlopen(Request(f"{API}{path}", data=data, headers=headers), timeout=120) as response:
            return json.load(response)
    except HTTPError as error:
        raise ValueError(f"CurseForge answered {error.code}: {error.read().decode('utf-8', 'replace')}") from None


def form(metadata: dict, archive: Path):
    mark = uuid.uuid4().hex
    body = (
        f'--{mark}\r\nContent-Disposition: form-data; name="metadata"\r\n\r\n'
        f"{json.dumps(metadata)}\r\n"
        f'--{mark}\r\nContent-Disposition: form-data; name="file"; filename="{archive.name}"\r\n'
        "Content-Type: application/zip\r\n\r\n"
    ).encode("utf-8") + archive.read_bytes() + f"\r\n--{mark}--\r\n".encode("utf-8")
    return body, f"multipart/form-data; boundary={mark}"


def publish(repo: Path, dry: bool) -> str:
    toc = (repo / "RaidManagerForever" / "RaidManagerForever.toc").read_text(encoding="utf-8-sig")
    archive = build_archive(repo)
    version = archive.stem.partition("-")[2]
    game = interface_version(toc)
    metadata = {
        "changelog": changes((repo / "CHANGELOG.en.md").read_text(encoding="utf-8-sig"), version),
        "changelogType": "markdown",
        "displayName": version,
        "releaseType": "release",
    }
    if dry:
        return f"{archive.name} for game {game}\n{json.dumps(metadata, indent=2)}"
    token = os.environ.get("CF_API_KEY", "").strip()
    if not token:
        raise ValueError("CF_API_KEY is empty: add the repository secret")
    ids = [item["id"] for item in send("/game/versions", token) if item["name"] == game]
    if not ids:
        raise ValueError(f"CurseForge lists no game version {game}")
    metadata["gameVersions"] = ids
    body, content = form(metadata, archive)
    answer = send(f"/projects/{PROJECT}/upload-file", token, body, content)
    return f"Uploaded {archive.name}, file {answer['id']}"


if __name__ == "__main__":
    try:
        print(publish(Path(__file__).resolve().parent, "--dry-run" in sys.argv[1:]))
    except (OSError, URLError, ValueError) as error:
        sys.exit(str(error))
