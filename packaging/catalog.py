"""Build a browsable component index from the projects shipped with FreeDelphi."""
import html
import json
import os
from pathlib import Path
import re
import sys
import xml.etree.ElementTree as ET

# Paths in the Lazarus 4.4 source archive bundled with the application.
UPSTREAM = """
SynEdit/Completion/SynCompletionSample.lpi
SynEdit/SynAnyHighlighter/synanysynhighlighter.lpi
combobox/combobox.lpi
comdialogs/comdialogs.lpi
cooltoolbar/project1.lpi
dragimagelist/project1.lpi
filteredits/filtereditsdemo.lpi
gridexamples/columneditors/stringgrideditor.lpi
helphtml/htmlhelp1.lpi
imagelist/project1.lpi
listview/listviewtest.lpi
listview_example/listview.lpi
memo/memotest.lpi
notebook/notebooktest.lpi
popupnotifier/popupnotifierdemo.lpi
propstorage/project1.lpi
std_actions/project1.lpi
trayicon/wndtray.lpi
treeview/tv_add_remove.lpi
virtualtreeview/vst_advanced/Advanced.lpi
bidi/project1.lpi
groupedcontrol/EditButtonDemo.lpi
levelgraph/lvlgraph_dependencies.lpi
lazresexplorer/resexplorer.lpi
codepageconverter/lazconverter.lpi
../components/images/examples/imagesexample.lpi
../components/tachart/demo/charteditor/charteditordemo.lpi
../components/tachart/demo/multi/multidemo.lpi
../components/tachart/demo/datapointtools/datapointtooldemo.lpi
""".split()


def usages(project):
    config = ET.parse(project)
    packages = [n.get("Value") for n in config.findall(".//RequiredPackages/*/PackageName")]
    for node in config.findall(".//ProjectOptions/Units/*/Filename"):
        unit = project.parent / node.get("Value").replace("\\", "/")
        if unit.suffix.lower() not in {".lpr", ".pas", ".pp"}:
            continue
        for source in (unit, unit.with_suffix(".lfm")):
            if not source.is_file():
                continue
            data = source.read_text(errors="replace")
            pattern = (r"^\s*(?:object|inherited|inline)\s+\w+\s*:\s*(T\w+)" if source.suffix == ".lfm"
                       else r"\b(T\w+)\s*\.\s*Create(?:New)?\s*\(")
            for name in re.findall(pattern, data, re.I | re.M):
                yield name.lower(), source, packages
            if source.suffix != ".lfm":
                for name in re.findall(r"\bas\s+(T\w+)\b", data, re.I):
                    yield name.lower(), source, packages
                for name in re.findall(r"\bAddPart\((TSynGutter\w+),", data, re.I):
                    yield name.lower(), source, packages
                # Splitter sides are created by LCL. Binding a dataset field also
                # uses an existing component instead of constructing a new one.
                if re.search(r"\bSplit\.Sides\[", data) and "TPairSplitter.Create" in data:
                    yield "tpairsplitterside", source, packages
                if re.search(r"\bField\s*:\s*TField\b", data, re.I) and "Field.AsString" in data:
                    yield "tfield", source, packages
                for base in re.findall(r"^\s*\w+\s*=\s*class\((T\w+)\)", data, re.I | re.M):
                    yield base.lower(), source, packages


def generate(examples, upstream, knowledge, output):
    output.parent.mkdir(parents=True, exist_ok=True)
    def link(path):
        target = os.path.relpath(path, output.parent)
        return f'<a href="{html.escape(target, quote=True)}">{html.escape(path.name)}</a>'

    components = {key.split("/")[-1]: value.get("page") or "Supporting components"
                  for key, value in json.loads(knowledge.read_text()).items() if value.get("installed")}
    entries = {}
    projects = sorted(examples.glob("*/*.lpi")) + [upstream / item for item in UPSTREAM]
    for project in projects:
        for name, source, packages in usages(project):
            entries.setdefault(name, {}).setdefault(project, (source, packages))
    rows = []
    for name, page in sorted(components.items(), key=lambda row: (row[1], row[0])):
        for project, (source, packages) in entries.get(name.lower(), {}).items():
            rows.append(f'<tr><td>{html.escape(page)}</td><td>{name}</td><td>{link(project)}</td>'
                        f'<td>{link(source)}</td><td>{html.escape(", ".join(packages))}</td></tr>')
    output.write_text('<!doctype html><html lang="zh-CN"><meta charset="utf-8">'
                      '<title>FreeDelphi 组件样例</title><style>body{font:16px system-ui;margin:2em}'
                      'td,th{text-align:left;padding:.4em;border-bottom:1px solid #bbb}</style>'
                      '<h1>FreeDelphi 组件样例</h1><p>按组件名查找，在 IDE 中打开对应的 .lpi 项目。'
                      '源码列指向创建组件的程序或窗体资源。</p><table><thead><tr>'
                      '<th>组件页</th><th>组件</th><th>项目</th><th>源码</th><th>依赖包</th>'
                      '</tr></thead><tbody>' + ''.join(rows) + '</tbody></table></html>')
    return {name for name in components if name.lower() in entries}


if __name__ == "__main__":
    generate(*(Path(arg).resolve() for arg in sys.argv[1:]))
