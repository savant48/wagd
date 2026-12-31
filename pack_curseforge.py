"""Build the RaidManagerForever release ZIP from the TOC and bundled assets."""

import io
import re
import sys
from pathlib import Path
from zipfile import ZIP_DEFLATED, ZipFile


MODULES = ("RaidManagerForever_Shopping",)


def build_archive(repo: Path) -> Path:
    addon = repo / "RaidManagerForever"
    toc = addon / "RaidManagerForever.toc"
    lines = toc.read_text(encoding="utf-8-sig").splitlines()
    version = next(
        (line.partition(":")[2].strip() for line in lines if line.startswith("## Version:")),
        "",
    )
    if not re.fullmatch(r"[0-9][A-Za-z0-9._+-]*", version):
        raise ValueError(f"Invalid or missing Version in {toc.name}")

    paths = [toc.name]
    paths.extend(
        line.strip().replace("\\", "/")
        for line in lines
        if line.strip() and not line.lstrip().startswith("#")
    )
    paths.extend((
        "Media/Icon.tga",
        "Media/NotoSans-Bold.ttf",
        "Media/NotoSans-Regular.ttf",
        "Media/OFL.txt",
        "Media/Fonts/Philosopher-Regular.ttf",
        "Media/Fonts/Philosopher-Bold.ttf",
        "Media/Fonts/Philosopher-OFL.txt",
        "Media/Fonts/Exo2-Regular.ttf",
        "Media/Fonts/Exo2-Bold.ttf",
        "Media/Fonts/Exo2-OFL.txt",
        "Media/Fonts/AlegreyaSans-Regular.ttf",
        "Media/Fonts/AlegreyaSans-Bold.ttf",
        "Media/Fonts/AlegreyaSans-OFL.txt",
        "Media/Fonts/Forum-Regular.ttf",
        "Media/Fonts/Forum-OFL.txt",
        "Media/Fonts/CormorantSC-Regular.ttf",
        "Media/Fonts/CormorantSC-Bold.ttf",
        "Media/Fonts/CormorantSC-OFL.txt",
        "Media/Fonts/Jura-Regular.ttf",
        "Media/Fonts/Jura-Bold.ttf",
        "Media/Fonts/Jura-OFL.txt",
        "Media/Fonts/Pangolin-Regular.ttf",
        "Media/Fonts/Pangolin-OFL.txt",
        "Media/Fonts/Comfortaa-Regular.ttf",
        "Media/Fonts/Comfortaa-Bold.ttf",
        "Media/Fonts/Comfortaa-OFL.txt",
        "Media/Symbols.tga",
        "Media/Coins.tga",
        "Media/Home.tga",
        "Media/Water.tga",
        "Media/Bug.tga",
        "Media/Ring.tga",
        "Media/Burst.tga",
        "Media/Wave.tga",
        "Media/Flash.tga",
        "Media/Round/Fill.tga",
        "Media/Round/Rim2.tga",
        "Media/Round/Rim3.tga",
        "Media/Round/Rim4.tga",
        "Media/Round/Rim5.tga",
        "Media/Round/Rim6.tga",
        "Media/Round/Mask.tga",
    ))

    paths.extend(f"Media/Sounds/{source.name}" for source in sorted((addon / "Media" / "Sounds").glob("*.ogg")))

    bundle = io.BytesIO()
    with ZipFile(bundle, "w", compression=ZIP_DEFLATED) as archive:
        for entry in dict.fromkeys(paths):
            relative = Path(entry)
            source = addon / relative
            if relative.anchor or ".." in relative.parts or not source.resolve().is_relative_to(addon):
                raise ValueError(f"File must be inside {addon.name}: {entry}")
            archive.write(source, f"{addon.name}/{relative.as_posix()}")
        # Optional modules ship whole, each in a folder of its own.
        for module in MODULES:
            for source in sorted((repo / module).rglob("*")):
                if source.is_file():
                    archive.write(source, source.relative_to(repo).as_posix())

    with ZipFile(bundle) as archive:
        invalid = archive.testzip()
        if invalid:
            raise ValueError(f"Invalid ZIP entry: {invalid}")

    destination = repo / f"{addon.name}-{version}.zip"
    output = destination.open("xb")
    try:
        with output:
            output.write(bundle.getbuffer())
    except OSError:
        destination.unlink()
        raise
    return destination


if __name__ == "__main__":
    try:
        print(build_archive(Path(__file__).resolve().parent))
    except (OSError, ValueError) as error:
        sys.exit(str(error))
