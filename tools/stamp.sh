#!/bin/bash
# tools/stamp.sh — run after tools/docs-build.py (make docs does both). Fingerprints the stylesheet and script links
# in every docs/*.html page (?v=<8 hex of the file's sha256>), so a browser that cached an old site.css never shows
# a new page with it. Adapted from the Dozable site's stamp.sh (dozable/website, MIT).
set -euo pipefail
cd "$(dirname "$0")/../docs"
python3 - <<'PY'
import glob, hashlib, re
fp = {a: hashlib.sha256(open(a, 'rb').read()).hexdigest()[:8] for a in ('site.css', 'docs.css', 'docs.js')}
pages = sorted(glob.glob('*.html'))
for page in pages:
    s = open(page, encoding='utf-8').read()
    for asset, h in fp.items():
        s = re.sub(r'(href|src)="%s(\?v=[0-9a-f]+)?"' % re.escape(asset), r'\1="%s?v=%s"' % (asset, h), s)
    open(page, 'w', encoding='utf-8').write(s)
print('stamp: %d pages, %s' % (len(pages), ', '.join('%s?v=%s' % kv for kv in fp.items())))
PY
