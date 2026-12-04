"""Install new example resources without overwriting a user's edited project."""
from pathlib import Path
import hashlib
import os
import shutil
import sys
import tempfile


# Unmodified files shipped with the first component kits can be upgraded in place.
PREVIOUS = {
    'README.md': ['a3a7172add04478f7ad488fc320f5e5dae3d59416cb34856ebb8a88544881272'],
    'examples/sqlite-library/librarydemo.lpr': ['4636f974bb1b70ceecbfc1cd583300bf6cbc54c5a7b6b7afbb4e4db79adceaac'],
    'components/fdregister.pas': ['28acf9bc7d975346ee102a2549491c87a759c1b38b9d63afd411171246643abd', 'c8d414457d23fda4d613598b19fdc169b2d77fb547245721a701b27dfabbc2cd'],
    'examples/custom-meter/custommeter.lpr': ['5d114dbffe2e0c8749da4abe5ed0833617ba816b5026f00fb26170385f7fcf14'],
}


def install(source, destination):
    for item in source.rglob("*"):
        if not item.is_file():
            continue
        target = destination / item.relative_to(source)
        previous = PREVIOUS.get(item.relative_to(source).as_posix(), ())
        replace = target.is_file() and previous and hashlib.sha256(target.read_bytes()).hexdigest() in previous
        if target.exists() and (not replace or target.read_bytes() == item.read_bytes()):
            continue
        target.parent.mkdir(parents=True, exist_ok=True)
        with tempfile.NamedTemporaryFile(dir=target.parent) as partial:
            with item.open("rb") as data:
                shutil.copyfileobj(data, partial)
            partial.flush()
            os.chmod(partial.name, 0o644)
            if replace:
                # Preserve the temporary file for its context manager to clean up.
                with tempfile.TemporaryDirectory(dir=target.parent) as stage:
                    update = Path(stage) / target.name
                    os.link(partial.name, update)
                    os.replace(update, target)
                continue
            try:
                os.link(partial.name, target)
            except FileExistsError:
                pass


if __name__ == "__main__":
    install(Path(sys.argv[1]), Path(sys.argv[2]))
