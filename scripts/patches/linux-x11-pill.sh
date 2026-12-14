#!/usr/bin/env bash
#===============================================================================
# linux-x11-pill.sh -- shape XWayland status windows from renderer rectangles.
#===============================================================================
set -euo pipefail

# shellcheck source=scripts/patches/_lib.sh
source "$(dirname "${BASH_SOURCE[0]}")/_lib.sh"
patch_begin "WISPR_LINUX_X11_PILL" "${1:-}" \
	'extract/nupkg/lib/net45/resources/app.asar'

python3 - "$BUNDLE" "$MARKER" <<'PY'
import io
import re
import sys

path, marker = sys.argv[1], sys.argv[2]
with io.open(path, 'r', encoding='utf-8', errors='surrogateescape') as f:
    src = f.read()

anchors = [
    ('const Q=new f.s0;',
     'const Q=new f.s0;/*' + marker + '''*/const usePillShape=process.platform===\"linux\"&&require(\"electron\").app.commandLine.getSwitchValue(\"ozone-platform\")===\"x11\";const pillRegions=new WeakMap;function updatePill(e,t){if(!e||e.isDestroyed()||ne)return;if(t){const n=e.getContentBounds();if(Math.abs(t.viewport.width-n.width)>2||Math.abs(t.viewport.height-n.height)>2)return;const r=f.Nc(t.rects,n),i=f.Nc(t.shapeRects,n);pillRegions.set(e,{hits:r,paint:i})}const r=pillRegions.get(e);if(r){const{hits:t,paint:n}=r;e.setShape([...t,...n].slice(0,128)),e.setIgnoreMouseEvents(!t.length)}}/*END_''' + marker + '*/'),
]

for old, new in anchors:
    found = src.count(old)
    if found != 1:
        sys.exit(f'ERROR: expected 1 X11 pill insertion anchor, found {found}.')
    src = src.replace(old, new)

replacements = [
    ('($=(0,g.Bi)(e))', '(usePillShape?updatePill(e):($=(0,g.Bi)(e)))'),
    ('else(0,g.cM)(n,t.rects);', 'else if(usePillShape)updatePill(n,t);else(0,g.cM)(n,t.rects);'),
    ('ne||(e?re(d.RA.statusWindow):J()?.setIgnoreMouseEvents',
     'ne||(e||usePillShape?re(d.RA.statusWindow):J()?.setIgnoreMouseEvents'),
    ('(0,g.PK)(r),M.H8&&Q.invalidateBounds()',
     '(0,g.PK)(r),usePillShape&&(pillRegions.delete(r),r.setShape([]),r.setIgnoreMouseEvents(!0)),M.H8&&Q.invalidateBounds()'),
]
for old, new in replacements:
    found = src.count(old)
    if found != 1:
        sys.exit(f'ERROR: expected 1 X11 pill anchor, found {found}: {old}')
    src = src.replace(old, new)

with io.open(path, 'w', encoding='utf-8', errors='surrogateescape') as f:
    f.write(src)
PY

patch_verify_marker
patch_expect_shape -qF \
	'updatePill(n,t)' -- 'X11 pill report handler not in expected form.'
patch_finish 'X11 status pill shaped from renderer rectangles.'
