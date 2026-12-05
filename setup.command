#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
export PATH="/opt/homebrew/bin:/usr/local/bin:$PATH"
command -v fpc >/dev/null || brew install fpc
if [[ "$(fpc -iV)" != 3.2.2 ]]; then
  echo '此配置需要 Free Pascal 3.2.2。' >&2
  exit 1
fi
[[ -x /opt/homebrew/opt/lld@20/bin/ld64.lld ]] || brew install lld@20
[[ -d /Library/Developer/CommandLineTools/SDKs/MacOSX26.5.sdk ]] || { echo "需要 macOS 26.5 SDK" >&2; exit 1; }
compiler="$PWD/toolchain/fpc"
mkdir -p .tools/profile
if [[ ! -f .tools/profile/component-knowledge.json ]]; then
  cp branding/component-knowledge.json .tools/profile/component-knowledge.json
fi
cd .tools
unpack() {
  local url=$1 archive=$2 hash=$3 directory=$4
  [[ -d "$directory" ]] && return
  curl -fL --retry 2 "$url" -o "$archive"
  echo "$hash  $archive" | shasum -a 256 -c -
  local stage
  stage=$(mktemp -d ./extract.XXXXXX)
  tar -xzf "$archive" -C "$stage"
  mv "$stage/$directory" .
  rmdir "$stage"
}
ide=lazarus-lazarus_4_4
unpack "https://gitlab.com/freepascal.org/lazarus/lazarus/-/archive/lazarus_4_4/$ide.tar.gz" lazarus.tar.gz 816c95c7d82d72921bf35ae9b03c3102011363985cb45f64a84bb17232c98c03 "$ide"
unpack "https://downloads.freepascal.org/fpc/dist/3.2.2/source/fpc-3.2.2.source.tar.gz" fpc-source.tar.gz d542e349de246843d4f164829953d1f5b864126c5b62fd17c9b45b33e23d2f44 fpc-3.2.2
if [[ ! -x "$ide/lazarus" || ! -x "$ide/lazbuild" || ! -e "$ide/.freedelphi" ||
      ../assistant/ComponentKnowledge.pas -nt "$ide/.freedelphi" || ../assistant/aioptions.lfm -nt "$ide/.freedelphi" || ../assistant/FreeDelphiAI.pas -nt "$ide/.freedelphi" || ../toolchain/brand-ide.py -nt "$ide/.freedelphi" || ../branding/ide.res -nt "$ide/.freedelphi" || ../branding/splash_logo.res -nt "$ide/.freedelphi" ]]; then
  cp ../assistant/ComponentKnowledge.pas "$ide/ide/componentknowledge.pas"
  cp ../assistant/aioptions.lfm "$ide/ide/"
  cp ../assistant/FreeDelphiAI.pas "$ide/ide/freedelphiai.pas"
  python3 ../toolchain/brand-ide.py "$ide"
  cp ../branding/splash_logo.res "$ide/images/splash_logo.res"
  cp ../branding/ide.res "$ide/ide/lazarus.res"
  touch "$ide/ide/splash.pp" "$ide/ide/lazarus.pp"
  make -C "$ide" all LCL_PLATFORM=cocoa FPC="$compiler"
  touch "$ide/.freedelphi"
fi
# Link the design-time package into the IDE so the palette is available at startup.
controls_stamp="$ide/.freedelphi-example-design-packages"
controls_package="$PWD/../components/freedelphicontrols.lpk"
if [[ ! -e "$controls_stamp" || "$ide/.freedelphi" -nt "$controls_stamp" || ../setup.command -nt "$controls_stamp" ]] ||
   [[ -n "$(find ../components -maxdepth 1 -type f -newer "$controls_stamp" -print -quit)" ]]; then
  "$ide/lazbuild" "--pcp=$PWD/profile" "--lazarusdir=$PWD/$ide" "--compiler=$compiler" \
    --widgetset=cocoa --add-package --build-ide= "$controls_package" \
    "$PWD/$ide/components/tachart/tachartlazaruspkg.lpk" \
    "$PWD/$ide/components/rtticontrols/runtimetypeinfocontrols.lpk" \
    "$PWD/$ide/components/lazcontrols/design/lazcontroldsgn.lpk" \
    "$PWD/$ide/components/virtualtreeview/laz.virtualtreeview_package.lpk" \
    "$PWD/$ide/components/printers/design/printers4lazide.lpk"
  touch "$controls_stamp"
fi
# Repair a missing profile link even when the IDE binary is already current.
"$ide/lazbuild" "--pcp=$PWD/profile" "--lazarusdir=$PWD/$ide" "--compiler=$compiler" \
  --add-package-link "$controls_package"
app=../FreeDelphi.app/Contents/MacOS/FreeDelphi
if [[ ! -x "$app" || "$ide/lazarus" -nt "$app" ]]; then
  cp "$ide/lazarus" "$app.new"
  mv "$app.new" "$app"
fi
if [[ ! -f profile/environmentoptions.xml ]]; then
  python3 - "$PWD/$ide" "$compiler" "$PWD/fpc-3.2.2" <<'PY'
import sys
import xml.etree.ElementTree as ET
root = ET.Element("CONFIG")
env = ET.SubElement(root, "EnvironmentOptions")
ET.SubElement(env, "Version", Value="112", Lazarus="4.4")
ET.SubElement(env, "Language", ID="zh_CN")
for name, value in zip(("LazarusDirectory", "CompilerFilename", "FPCSourceDirectory"), sys.argv[1:]):
    ET.SubElement(env, name, Value=value)
ET.ElementTree(root).write("profile/environmentoptions.xml", encoding="utf-8", xml_declaration=True)
PY
fi
python3 ../toolchain/configure-debugger.py profile/debuggeroptions.xml
# Install the completion defaults once so later IDE preferences take precedence.
if [[ ! -f profile/.completion-configured ]]; then
  python3 - <<'PY'
from pathlib import Path
import xml.etree.ElementTree as ET

for filename, section, group, settings in [
    ("codetoolsoptions.xml", "CodeToolsOptions", "IdentifierCompletion",
     {"AutoInvokeOnType": "True", "OnTypeMinLength": "2",
      "AutoStartAfterPoint": "True", "OnTypeUseTimer": "True"}),
    ("editoroptions.xml", "EditorOptions", "CodeTools", {"AutoDelayInMSec": "300"}),
]:
    path = Path("profile") / filename
    tree = ET.parse(path) if path.exists() else ET.ElementTree(ET.Element("CONFIG"))
    node = tree.getroot()
    for tag in (section, group):
        child = node.find(tag)
        node = child if child is not None else ET.SubElement(node, tag)
    node.attrib.update(settings)
    tmp = path.with_suffix(".tmp")
    tree.write(tmp, encoding="utf-8", xml_declaration=True)
    tmp.replace(path)
PY
  touch profile/.completion-configured
fi
# Migrate the previous local IDE identity once when opening its existing profile.
if grep -Fq "$PWD/$ide/lazarus" profile/environmentoptions.xml; then
  python3 - "$PWD/$ide/lazarus" <<'PYM'
import sys
import xml.etree.ElementTree as ET
path = "profile/environmentoptions.xml"
tree = ET.parse(path)
node = tree.find("./EnvironmentOptions/LastCalledByLazarusFullPath")
if node is not None and node.get("Value") == sys.argv[1]:
    node.set("Value", "")
    tree.write(path, encoding="utf-8", xml_declaration=True)
PYM
fi
helper=../FreeDelphi.app/Contents/MacOS/FreeDelphiAssistant
if [[ ! -x "$helper" || ../assistant/Assistant.swift -nt "$helper" ]]; then
  xcrun swiftc -target arm64-apple-macos12.0 ../assistant/Assistant.swift -o "$helper.new"
  mv "$helper.new" "$helper"
fi
python3 ../packaging/catalog.py ../examples "$ide/examples" ../branding/component-knowledge.json component-catalog.html
