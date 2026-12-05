"""Build Lazarus palette resources from 24-unit vector drawings (run from any directory)."""
from pathlib import Path
import subprocess
from tempfile import TemporaryDirectory

folder = Path(__file__).resolve().parent
root = folder.parents[1]
# Each silhouette identifies a function even on a monochrome display.
icons = {
    'TFDAITool': ('#a45618', '<path d="m4 20 9-9a6 6 0 0 1 6-8l-4 4 2 2 4-4a6 6 0 0 1-7 8l-8 9z"/>'),
    'TFDAIToolSession': ('#006968', '<rect x="2" y="9" width="6" height="6" rx="1"/><path d="M8 12h4V5h4m-4 7v7h4"/><circle cx="19" cy="5" r="3"/><circle cx="19" cy="19" r="3"/>'),
    'TFDImageViewer': ('#287c59', '<rect x="2" y="4" width="20" height="16" rx="3"/><circle cx="8" cy="9" r="1.3"/><path d="m4 17 5-5 3 3 4-5 4 6"/>'),
    'TFDMediaPlayer': ('#953f68', '<rect x="2" y="3" width="20" height="18" rx="3"/><path d="m10 8 6 4-6 4z M4 7h1m-1 5h1m-1 5h1m14-10h1m-1 5h1m-1 5h1"/>'),
    'TFDAIEnvironment': ('#386287', '<path d="M3 5h6m5 0h7M3 12h11m5 0h2M3 19h2m5 0h11"/><circle cx="11" cy="5" r="2.5"/><circle cx="16" cy="12" r="2.5"/><circle cx="8" cy="19" r="2.5"/>'),
    'TFDAIAttachments': ('#6953a1', '<path d="m8 13 7-7a3 3 0 0 1 4 4l-9 9a5 5 0 0 1-7-7l10-10m-7 13 9-9"/>'),
    'TFDAIRequest': ('#126f86', '<path d="m2 10 19-7-6 18-4-7-9-4z M11 14l6-7"/>'),
    'TFDAIResponse': ('#237056', '<path d="M3 3h18v13H9l-5 5v-5H3z M9 7l-2 2 2 2m6-4 2 2-2 2"/>'),
    'TFDAIStream': ('#007779', '<path d="M2 12h4l3-8 4 16 3-11 2 3h4"/>'),
    'TFDMarkdownView': ('#375d9b', '<rect x="2" y="4" width="20" height="16" rx="2"/><path d="M5 15V9l3 4 3-4v6m6-6v6m-2-2 2 2 2-2"/>'),
    'TFDStreamingMarkdownView': ('#4956a6', '<path d="M3 3h14v7M3 3v17h8M6 12V7l3 3 3-3v5m1 6 3-3-3-3m5 6 3-3-3-3"/>'),
    'TFDOpenAIFlare': ('#a45214', '<path d="m12 2 2.2 7.8L22 12l-7.8 2.2L12 22l-2.2-7.8L2 12l7.8-2.2z M18 5l2-2M4 20l2-2"/>'),
    'TFDGeminiNanoBanana': ('#91700c', '<path d="M3 12c4 6 12 3 14-6l2-3 2 1-2 4c0 10-9 16-15 11l-2-4z M6 17c4 2 9-1 11-5"/>'),
    'TFDSeedreamFlash': ('#277052', '<path d="M3 16C1 6 9 3 15 3c0 5-2 11-9 12m-3 5L13 6m4 4-4 7h4l-1 5 6-9h-5z"/>'),
}
with TemporaryDirectory() as work:
    work = Path(work)
    for name, (color, shapes) in icons.items():
        svg = f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="{color}" stroke-width="2" stroke-linejoin="round" stroke-linecap="round">{shapes}</svg>'
        for suffix, size in [('',24),('_150',36),('_200',48)]:
            target = work / (name.lower()+suffix+'.png')
            subprocess.run(['rsvg-convert','-w',str(size),'-h',str(size),'-o',target],input=svg.encode(),check=True)
    subprocess.run([root/'.tools/lazarus-lazarus_4_4/tools/lazres',folder.parent/'fdpalette.res',*sorted(p.name for p in work.glob('*.png'))],cwd=work,check=True)
