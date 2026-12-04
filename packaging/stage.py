"""Assemble a relocatable Apple Silicon release from a completed setup.command build."""
from pathlib import Path
import os, plistlib, shutil, subprocess, sys
import xml.etree.ElementTree as ET

root=Path(__file__).resolve().parent.parent
app=Path(sys.argv[1]).resolve()
if app.exists(): raise SystemExit("Use a fresh staging directory")
shutil.copytree(root/"FreeDelphi.app",app)
mac=app/"Contents/MacOS"; res=app/"Contents/Resources"; tools=res/"tools"; tools.mkdir()
libs=app/"Contents/Frameworks"; libs.mkdir()
def run(*args): subprocess.run(list(map(str,args)),check=True)
def copy(src,dst): shutil.copy2(src,dst); os.chmod(dst,0o755)
for sub in ["sources","overlay","Counter","Licenses"]: (res/sub).mkdir()
for f in ["lazarus.tar.gz","fpc-source.tar.gz"]: shutil.copy(root/".tools"/f,res/"sources"/f)
for directory,files in [('assistant',['FreeDelphiAI.pas','ComponentKnowledge.pas','aioptions.lfm']),('toolchain',['brand-ide.py']),('branding',['splash_logo.res','ide.res','component-knowledge.json'])]:
    for f in files: shutil.copy(root/directory/f,res/"overlay"/f)
for f in ["counter.lpr","unit1.pas","unit1.lfm","mainform.pas","mainform.lfm"]: shutil.copy(root/"examples/counter"/f,res/"Counter"/f)
tree=ET.parse(root/"examples/counter/counter.lpi"); units=tree.find(".//ProjectOptions/Units")
for node in list(units):
    if node.find("Filename").get("Value") not in ["counter.lpr","mainform.pas","unit1.pas"]: units.remove(node);continue
    for child in list(node):
        if child.tag not in ["Filename","UnitName","ComponentName","HasResources","ResourceBaseClass","IsPartOfProject"]: node.remove(child)
    if node.find("Filename").get("Value")=="unit1.pas":
        for key,value in [("Loaded","True"),("LoadedDesigner","True"),("EditorIndex","0")]:
            ET.SubElement(node,key,Value=value)
units.set("Count",str(len(units))); tree.write(res/"Counter/counter.lpi",encoding="utf-8")
# Preserve project-relative component and fixture paths in the writable sample kit.
kit = res / "ComponentKit"
shutil.copytree(root / "components", kit / "components",
                ignore=shutil.ignore_patterns("lib", "backup", "*.compiled", ".DS_Store"))
for project in (root / "examples").iterdir():
    if project.is_dir() and project.name != "counter":
        shutil.copytree(project, kit / "examples" / project.name,
                        ignore=shutil.ignore_patterns("lib", "backup", "*.lps", ".DS_Store"))
shutil.copy(root / "examples/README.md", kit / "README.md")
for f in ["start","profile.py","install-examples.py","catalog.py"]: copy(root/"packaging"/f,res/f)
run("clang","-arch","arm64",root/"packaging/launcher.c","-o",mac/"StartFreeDelphi")
run("xcrun","swiftc","-target","arm64-apple-macos12.0",root/"assistant/Assistant.swift","-o",mac/"FreeDelphiAssistant")
copy(root/".tools/lazarus-lazarus_4_4/lazbuild",mac/"lazbuild")
fpc=Path("/opt/homebrew/opt/fpc")
shutil.copytree(fpc/"lib/fpc/3.2.2/units",res/"units",symlinks=True)
for name in ["ppca64","fpcres"]: copy(fpc/"bin"/name,tools/name)
copy(root/"packaging/fpc",tools/"fpc")
shutil.copy(root/"packaging/fpc.cfg",tools/"fpc.cfg")
for name,old,new in [('ld','/opt/homebrew/opt/lld@20/bin/ld64.lld','"$(dirname "$0")/ld64.lld"'),('clang','"/Library/Developer/CommandLineTools/usr/bin/clang"','subprocess.check_output(["/usr/bin/xcrun","--find","clang"],text=True).strip()')]:
    out=tools/name;out.write_text((root/"toolchain"/name).read_text().replace(old,new));out.chmod(0o755)
lld=Path("/opt/homebrew/opt/lld@20"); seen=set()
def install_binary(src,dst):
    if dst in seen:return
    seen.add(dst);copy(src,dst)
    lines=subprocess.check_output(["otool","-L",str(src)],text=True).splitlines()[1:]
    for line in lines:
        dep=line.strip().split(" (")[0]
        if not dep.startswith(("@rpath/","/opt/homebrew/")):continue
        actual=lld/"lib"/Path(dep).name if dep.startswith("@rpath/") else Path(dep)
        lib=libs/actual.name
        if lib==dst:
            run("install_name_tool","-id","@rpath/"+lib.name,dst);continue
        install_binary(actual,lib)
        run("install_name_tool","-change",dep,"@loader_path/"+os.path.relpath(lib,dst.parent),dst)
install_binary(lld/"bin/ld64.lld",tools/"ld64.lld")
for f in (root/".tools/lazarus-lazarus_4_4").glob("COPYING*"): shutil.copy(f,res/"Licenses"/f.name)
for package in ['lld@20','llvm@20','zstd']:
    base=Path('/opt/homebrew/opt')/package
    for f in list(base.glob('LICENSE*'))+list(base.glob('share/doc/*/LICENSE*')): shutil.copy(f,res/'Licenses'/(package+'-'+f.name))
plist=app/"Contents/Info.plist";data=plistlib.loads(plist.read_bytes());data.update(CFBundleShortVersionString="1.0.3",CFBundleVersion="1.0.3");plist.write_bytes(plistlib.dumps(data))
run(sys.executable,root/'packaging/audit-secrets.py',app)
for path in [*libs.glob('*.dylib'),tools/'ld64.lld',tools/'ppca64',tools/'fpcres',mac/'lazbuild',mac/'FreeDelphiAssistant',mac/'FreeDelphi',app]:
    run('codesign','--force','--options','runtime','--timestamp','--sign',os.environ['SIGN_ID'],path)
