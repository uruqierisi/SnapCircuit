"""Phase 18F requirements matrix helper.

init:  python matrix.py init      (writes docs/PHASE18F_REQUIREMENTS_MATRIX.md from reqs.txt)
set:   python matrix.py set ID[,ID...] status=COMPLETE files="a;b" tests=".." runtime=".." visual=".." issues=".." commit=".."
stats: python matrix.py stats
"""
import re, sys, pathlib, collections
ROOT = pathlib.Path(__file__).resolve().parents[3]
DOC = ROOT / 'docs' / 'PHASE18F_REQUIREMENTS_MATRIX.md'
SRC = pathlib.Path(__file__).with_name('reqs.txt')
COLS = ['id', 'section', 'requirement', 'priority', 'status', 'files', 'tests', 'runtime', 'visual', 'issues', 'commit']
HEAD = ['Requirement ID', 'Brief §', 'Exact requirement', 'Priority', 'Status', 'Implementation files', 'Automated test evidence', 'Runtime evidence', 'Visual verification', 'Outstanding issues', 'Commit']
ALLOWED = {'NOT STARTED', 'IN PROGRESS', 'IMPLEMENTED', 'TESTED', 'VISUALLY VERIFIED', 'COMPLETE', 'BLOCKED', 'FAILED', 'NOT APPLICABLE'}

PREAMBLE = """# Phase 18F — Requirements traceability matrix

Source: `docs/PHASE18F_MASTER_BRIEF.md` (authoritative, unmodified).
Every actionable requirement of the brief has one row; compound
requirements are split into independently verifiable rows. IDs are
prefixed `18F-`. Allowed statuses: NOT STARTED, IN PROGRESS, IMPLEMENTED,
TESTED, VISUALLY VERIFIED, COMPLETE, BLOCKED, FAILED, NOT APPLICABLE.

"""

def esc(s):
    return s.replace('|', '\\|').replace('\n', ' ')

def parse():
    rows = []
    for line in DOC.read_text(encoding='utf-8').splitlines():
        if not line.startswith('| 18F-'):
            continue
        cells = [c.strip().replace('\\|', '|') for c in re.split(r'(?<!\\)\|', line.strip())[1:-1]]
        rows.append(dict(zip(COLS, cells)))
    return rows

def write(rows):
    out = [PREAMBLE, '## Summary', '', summary(rows), '', '## Matrix', '',
           '| ' + ' | '.join(HEAD) + ' |', '|' + '---|' * len(HEAD)]
    for r in rows:
        out.append('| ' + ' | '.join(esc(r[c]) for c in COLS) + ' |')
    DOC.write_text('\n'.join(out) + '\n', encoding='utf-8')

def summary(rows):
    by = collections.Counter(r['status'] for r in rows)
    lines = [f'Total requirements: {len(rows)}', '']
    lines += [f'- {k}: {v}' for k, v in sorted(by.items())]
    return '\n'.join(lines)

def init():
    rows = []
    for line in SRC.read_text(encoding='utf-8').splitlines():
        if not line.strip() or line.startswith('#'):
            continue
        rid, sec, pri, req = line.split('|', 3)
        rows.append(dict(id='18F-' + rid, section=sec, requirement=req, priority=pri, status='NOT STARTED',
                         files='—', tests='—', runtime='—', visual='—', issues='—', commit='—'))
    write(rows)

def setf(ids, kv):
    rows = parse()
    want = {i if i.startswith('18F-') else '18F-' + i for i in ids.split(',')}
    seen = set()
    for r in rows:
        if r['id'] in want:
            seen.add(r['id'])
            for k, v in kv.items():
                if k == 'status' and v not in ALLOWED:
                    sys.exit(f'bad status {v}')
                r[k] = v
    missing = want - seen
    if missing:
        sys.exit(f'unknown ids {missing}')
    write(rows)

if __name__ == '__main__':
    cmd = sys.argv[1]
    if cmd == 'init':
        init()
    elif cmd == 'set':
        kv = dict(a.split('=', 1) for a in sys.argv[3:])
        setf(sys.argv[2], kv)
    elif cmd == 'stats':
        print(summary(parse()))
