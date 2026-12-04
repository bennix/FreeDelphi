import sys
import subprocess
from pathlib import Path
import xml.etree.ElementTree as ET

profile, ide, compiler, source = sys.argv[1:]
def configure(filename, entries):
    path = Path(profile, filename)
    root = ET.parse(path).getroot() if path.exists() else ET.Element("CONFIG")
    for parts, attrs in entries:
        node = root
        for name in parts.split("/"):
            child = node.find(name)
            node = child if child is not None else ET.SubElement(node, name)
        node.attrib.update(attrs)
    tmp = path.with_suffix(".new")
    ET.ElementTree(root).write(tmp, encoding="UTF-8", xml_declaration=True)
    tmp.replace(path)
configure("environmentoptions.xml", [("EnvironmentOptions/"+k, {"Value":v}) for k,v in
    [("Version","112"),("LazarusDirectory",ide),("CompilerFilename",compiler),("FPCSourceDirectory",source)]])
if not Path(profile,"codetoolsoptions.xml").exists():
    configure("codetoolsoptions.xml",[("CodeToolsOptions/IdentifierCompletion",{"AutoInvokeOnType":"True","OnTypeMinLength":"2","AutoStartAfterPoint":"True"})])
if not Path(profile,"debuggeroptions.xml").exists():
    configure("debuggeroptions.xml",[("Debugger/Backends/Config",{"Active":"True","ConfigName":"Default","ConfigClass":"TFpLldbDebugger","DebuggerFilename":subprocess.check_output(["xcrun","--find","lldb"],text=True).strip()})])
