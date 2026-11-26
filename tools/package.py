"""Build the installable Alfred archive from the runtime source tree."""
import json
import plistlib
from pathlib import Path
from zipfile import ZipFile, ZipInfo, ZIP_DEFLATED

ROOT = Path(__file__).resolve().parents[1]
WORKFLOW = ROOT / 'workflow'
DEST = ROOT / 'dist' / 'Alfred Search.alfredworkflow'


def build():
    meta = plistlib.loads((WORKFLOW / 'info.plist').read_bytes())
    objects = {obj['type']: obj for obj in meta['objects']}
    ui = objects['alfred.workflow.userinterface.alfredui']
    for kind in ('input.keyword', 'trigger.fallback', 'trigger.external'):
        entry = objects['alfred.workflow.' + kind]
        assert meta['connections'][entry['uid']][0]['destinationuid'] == ui['uid']
    external = objects['alfred.workflow.trigger.external']['config']
    assert external['availableviaurlhandler'] and external['triggerid'] == 'search'
    assert ui['type'] == 'alfred.workflow.userinterface.alfredui'
    assert ui['config']['launchmode'] == 0, 'The UI must open within Alfred'
    ui_root = WORKFLOW / ui['config']['path']
    for path in ui_root.rglob('*.json'):
        json.loads(path.read_bytes())
    files = {str(p.relative_to(WORKFLOW)): p for p in WORKFLOW.rglob('*')
             if p.is_file() and p != WORKFLOW / 'prefs.plist'
             and not any(s.startswith('.') for s in p.relative_to(WORKFLOW).parts)}
    for guide in ('README.md', 'README.zh-CN.md'):
        files[guide] = ROOT / guide
    for image in (ROOT / 'docs' / 'screenshots').glob('*.png'):
        files[image.relative_to(ROOT).as_posix()] = image
    DEST.parent.mkdir(exist_ok=True)
    temporary = DEST.with_suffix('.tmp')
    with ZipFile(temporary, 'w') as archive:
        for name, path in sorted(files.items()):
            entry = ZipInfo(name)
            entry.create_system = 3
            mode = 0o100755 if path.stat().st_mode & 0o111 else 0o100644
            entry.external_attr = mode << 16
            archive.writestr(entry, path.read_bytes(), compress_type=ZIP_DEFLATED)
    with ZipFile(temporary) as archive:
        assert archive.testzip() is None
        assert archive.getinfo('Search.alfredui/scripts/search').external_attr >> 16 & 0o111
    temporary.replace(DEST)
    print(DEST)


if __name__ == '__main__':
    build()
