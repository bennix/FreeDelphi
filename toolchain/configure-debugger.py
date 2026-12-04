"""Initialize the Lazarus LLDB backend and repair stale executable paths."""
import os
from pathlib import Path
import shutil
import subprocess
import sys
from tempfile import NamedTemporaryFile
import xml.etree.ElementTree as ET

path = Path(sys.argv[1])
if path.exists():
    tree = ET.parse(path)
    backend = tree.find("./Debugger/Backends/Config[@Active='True']")
    if backend is not None and backend.get("ConfigClass") != "TFpLldbDebugger":
        sys.exit(0)
    if backend is not None and shutil.which(backend.get("DebuggerFilename", "")):
        sys.exit(0)
else:
    tree = ET.ElementTree(ET.Element("CONFIG"))
    backend = None

if backend is None:
    parent = tree.getroot()
    for tag in ("Debugger", "Backends"):
        child = parent.find(tag)
        parent = child if child is not None else ET.SubElement(parent, tag, Version="1")
    backend = ET.SubElement(parent, "Config", ConfigName="Default",
                            ConfigClass="TFpLldbDebugger", Active="True",
                            UID="{E1AC3AC4-667B-9578-B4F0-ABFB287B41F0}")

lldb = subprocess.check_output(["/usr/bin/xcrun", "--find", "lldb"], text=True).strip()
subprocess.run([lldb, "--version"], check=True, stdout=subprocess.DEVNULL)
backend.set("DebuggerFilename", lldb)
with NamedTemporaryFile(dir=path.parent, delete=False) as tmp:
    tree.write(tmp, encoding="utf-8", xml_declaration=True)
os.replace(tmp.name, path)
