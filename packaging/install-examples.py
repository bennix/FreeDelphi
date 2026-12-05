"""Install new example resources without overwriting a user's edited project."""
from pathlib import Path
import hashlib
import os
import shutil
import sys
import tempfile


# Unmodified files shipped with the first component kits can be upgraded in place.
PREVIOUS = {
    'components/freedelphicontrols.pas': ['d48f625a61d60516646871ba6db9d06c918a8a20c5113652796cc5d39fd91155'],
    'components/icons/build.py': ['2db73c3f9f2b556c4029eb9b5e505a137712da98c1aac61a55ead07131efab3d'],
    'components/fdpalette.res': ['fd0a9dac9ffd0f2d12103b45eeea7cffa9cd3e996741af090de13780a27cef56'],
    'components/fdai.pas': ['151e39264b32092f83ccdf68c20026e3e3082d7454d0565f5f25dd255da5e3a5'],
    'examples/streaming-chat/streamchat.lpi': ['500763d1ac29ad09fcaaddcc45528c5165beb04e9e0e2ee91d4bb9524d15dcb4'],
    'examples/media-studio/mediastudio.lpi': ['01647c962f42f8f698b038b1d60612c68fafe1f8baa1f330e7ba73330f323ae2'],
    'examples/image-models/imagemodels.lpi': ['762c1d0408deb05b33b0f2e2fdd48fde1723218a8955d32dfd585f22ff55eed2'],
    'examples/ai-response/airesponse.lpi': ['8215649ca8517ef6c97198a5bc85fc57fbebbe8b9ff789eff1c7c5175e9e048a'],
    'examples/ai-preview/aipreview.lpi': ['e3e419d2c64ec86e42ba5e2ce9c87b96e81d416fa8354d46701f20be6472b3f9'],
    'components/freedelphicontrols.lpk': ['1968f2fb1c949e6f0da19052e9068194bcf0c6fdabcd027891aa8226256c6df0', '2114e9991be58b91caff8db65aea9c933ad80ba373d1fa86f616966282ca94c2'],
    'README.md': ['a3a7172add04478f7ad488fc320f5e5dae3d59416cb34856ebb8a88544881272'],
    'examples/sqlite-library/librarydemo.lpr': ['4636f974bb1b70ceecbfc1cd583300bf6cbc54c5a7b6b7afbb4e4db79adceaac'],
    'components/fdregister.pas': ['c8d414457d23fda4d613598b19fdc169b2d77fb547245721a701b27dfabbc2cd', '28acf9bc7d975346ee102a2549491c87a759c1b38b9d63afd411171246643abd', 'c8d414457d23fda4d613598b19fdc169b2d77fb547245721a701b27dfabbc2cd'],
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
