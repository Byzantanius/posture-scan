#!/bin/bash
# Refreshes the two baked-in assets, then rebuilds scan.html.
#   • puzzles.json     — real puzzles from the CC0 Lichess puzzle database
#   • sprite_inner.svg — Cburnett piece set (CC BY-SA 3.0), the Lichess default
# Requires: curl, zstd, python3.  Run:  bash fetch_assets.sh && python3 build_scan.py
set -e
DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$DIR"

echo "→ Streaming a sample of the Lichess puzzle DB (stops early, not the full 300MB)"
curl -s https://database.lichess.org/lichess_db_puzzle.csv.zst \
  | zstd -dc 2>/dev/null | head -n 30000 > /tmp/ps_puzzles.csv

echo "→ Selecting a balanced, short-solution set"
python3 - "$DIR" << 'PY'
import csv, json, random, sys
random.seed(7)
rows = list(csv.reader(open('/tmp/ps_puzzles.csv')))[1:]
def rec(r): return dict(id=r[0], fen=r[1], moves=r[2].split(), rating=int(r[3]), themes=r[7].split())
recs = [rec(r) for r in rows if len(r) >= 8 and int(r[3]) < 2200]
plies = lambda r: len(r['moves']) - 1
m1 = [r for r in recs if 'mateIn1' in r['themes']]
m2 = [r for r in recs if 'mateIn2' in r['themes'] and plies(r) <= 3]
sh = [r for r in recs if 'mate' not in ' '.join(r['themes']).lower() and plies(r) <= 3
      and r['rating'] <= 1700 and 'crushing' in r['themes']]
for x in (m1, m2, sh): random.shuffle(x)
sel = m1[:60] + m2[:50] + sh[:50]; random.shuffle(sel)
goal = lambda r: 'Mate in 1' if 'mateIn1' in r['themes'] else 'Mate in 2' if 'mateIn2' in r['themes'] else 'Win material'
out = [dict(id=r['id'], fen=r['fen'], moves=r['moves'], rating=r['rating'], goal=goal(r)) for r in sel]
json.dump(out, open(sys.argv[1] + '/puzzles.json', 'w'))
print(f'   {len(out)} puzzles written')
PY

echo "→ Fetching Cburnett piece sprite"
curl -s -o /tmp/ps_sprite.svg https://cdn.jsdelivr.net/npm/cm-chessboard@8.7.6/assets/pieces/standard.svg
python3 - "$DIR" << 'PY'
import re, sys
raw = open('/tmp/ps_sprite.svg').read()
raw = re.sub(r'<\?xml[^>]*\?>', '', raw)
inner = re.sub(r'^.*?<svg[^>]*>', '', raw, count=1, flags=re.S)
inner = re.sub(r'</svg>\s*$', '', inner, flags=re.S)
inner = re.sub(r'<!--.*?-->', '', inner, count=1, flags=re.S).strip()
open(sys.argv[1] + '/sprite_inner.svg', 'w').write(inner)
print('   sprite saved')
PY

echo "✓ Assets refreshed. Now run:  python3 build_scan.py"
