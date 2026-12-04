"""Check a staged application or read-only mounted release. Never display matches."""
import argparse
import base64
import io
import re
import sys
import tarfile
import zipfile
from pathlib import Path

TOKEN = re.compile(rb'(?<![A-Za-z0-9])(?:sk-(?:or-v1-|zm-|zenmux-|proj-)?[A-Za-z0-9_-]{24,}|github_pat_[A-Za-z0-9_]{40,}|gh[pousr]_[A-Za-z0-9]{30,}|AIza[A-Za-z0-9_-]{35})(?![A-Za-z0-9])')


def audit(root, secret):
    forms = set()
    if secret:
        forms.update((secret, base64.b64encode(secret), secret.hex().encode()))
        for encoding in ('utf-16le', 'utf-16be'):
            forms.add(secret.decode().encode(encoding))
    files = members = 0
    findings = []

    def inspect(name, data):
        nonlocal members
        if any(value in data for value in forms) or TOKEN.search(data):
            findings.append(name)
        if data.startswith(b'PK\x03\x04') and zipfile.is_zipfile(io.BytesIO(data)):
            with zipfile.ZipFile(io.BytesIO(data)) as archive:
                for entry in archive.infolist():
                    if not entry.is_dir():
                        members += 1
                        inspect(name + '!' + entry.filename, archive.read(entry))
        elif name.lower().endswith(('.tar.gz', '.tgz', '.tar', '.tar.bz2', '.tar.xz')):
            with tarfile.open(fileobj=io.BytesIO(data), mode='r|*') as archive:
                for entry in archive:
                    if entry.isfile():
                        members += 1
                        inspect(name + '!' + entry.name, archive.extractfile(entry).read())

    for path in root.rglob('*'):
        if path.is_file() and not path.is_symlink():
            files += 1
            inspect(str(path.relative_to(root)), path.read_bytes())
    print(f'Checked {files} files and {members} archive members. Findings: {len(findings)}')
    for name in findings:
        print(name)
    return bool(findings)


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('root', type=Path)
    parser.add_argument('--key-stdin', action='store_true')
    args = parser.parse_args()
    if not args.root.is_dir():
        parser.error('Expected a staged app or mounted volume')
    secret = sys.stdin.buffer.readline().strip() if args.key_stdin else None
    if args.key_stdin and not secret:
        parser.error('Expected a nonempty key on standard input')
    sys.exit(audit(args.root, secret))
