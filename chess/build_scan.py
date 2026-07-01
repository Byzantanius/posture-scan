#!/usr/bin/env python3
"""Builds scan.html — a self-contained, Lichess-style chess puzzle gate.

Inlines two assets so the page works offline (opened via file://):
  • puzzles.json    — real puzzles from the CC0 Lichess puzzle database
  • sprite_inner.svg — the Cburnett piece set (CC BY-SA 3.0), the Lichess default

Regenerate:  python3 build_scan.py
Both asset files live next to this script (see fetch_assets.sh to refresh them).
"""
import json, pathlib

HERE = pathlib.Path(__file__).parent
puzzles = json.loads((HERE / "puzzles.json").read_text())
sprite = (HERE / "sprite_inner.svg").read_text()

HTML = r"""<!DOCTYPE html>
<html lang="en">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>Posture scan</title>
<style>
  :root{
    --bg:#0e1014; --panel:#161922; --ink:#e7e9ee; --muted:#8b909e;
    --accent:#7ea2ff; --good:#5fd0a0; --line:#272b39;
    --lt:#f0d9b5; --dk:#b58863;            /* lichess board */
    --sel:rgba(20,85,30,.5); --last:rgba(155,199,0,.41);
  }
  *{box-sizing:border-box;}
  html,body{height:100%;margin:0;}
  body{background:radial-gradient(1200px 700px at 50% -10%,#181c27 0%,var(--bg) 60%);
    color:var(--ink);font:15px/1.5 -apple-system,BlinkMacSystemFont,"SF Pro Text",Segoe UI,Roboto,sans-serif;
    display:grid;place-items:center;min-height:100%;-webkit-font-smoothing:antialiased;}
  .card{width:min(440px,94vw);background:linear-gradient(180deg,var(--panel),#13161e);
    border:1px solid var(--line);border-radius:16px;padding:22px;
    box-shadow:0 30px 80px rgba(0,0,0,.55);animation:rise .45s cubic-bezier(.2,.8,.2,1) both;}
  @keyframes rise{from{opacity:0;transform:translateY(10px) scale(.985);}}
  @keyframes fade{from{opacity:0;}}
  .top{display:flex;align-items:center;gap:10px;}
  .dot{width:8px;height:8px;border-radius:50%;background:var(--accent);
    box-shadow:0 0 0 4px rgba(126,162,255,.15);animation:pulse 2.4s ease-in-out infinite;}
  @keyframes pulse{50%{box-shadow:0 0 0 7px rgba(126,162,255,.05);}}
  .kicker{font-size:12px;letter-spacing:.14em;text-transform:uppercase;color:var(--muted);}
  h1{font-size:19px;margin:8px 0 2px;font-weight:600;}
  .sub{color:var(--muted);font-size:13px;margin:0 0 14px;}
  .meta{display:flex;justify-content:space-between;align-items:baseline;margin:0 0 8px;}
  .goal{font-size:14px;font-weight:600;} .goal b{color:var(--accent);}
  .turn{font-size:12px;color:var(--muted);}
  .rating{font-size:11px;color:#565b6b;}

  /* board */
  .board{position:relative;display:grid;grid-template-columns:repeat(8,1fr);
    width:100%;aspect-ratio:1;border-radius:4px;overflow:hidden;
    box-shadow:0 2px 10px rgba(0,0,0,.4);}
  .sq{position:relative;}
  .sq.lt{background:var(--lt);} .sq.dk{background:var(--dk);}
  .sq.sel{box-shadow:inset 0 0 0 100px var(--sel);}
  .sq.last{background-image:linear-gradient(var(--last),var(--last));}
  .sq .pc{position:absolute;inset:0;width:100%;height:100%;cursor:grab;
    transition:transform .12s;z-index:2;}
  .sq .pc:active{cursor:grabbing;}
  .sq.hop .pc{animation:hop .18s;}
  @keyframes hop{50%{transform:scale(1.08);}}
  .sq .co{position:absolute;font-size:10px;font-weight:700;line-height:1;
    pointer-events:none;z-index:1;opacity:.9;}
  .co.f{right:3px;bottom:2px;} .co.r{left:3px;top:2px;}
  .lt .co{color:var(--dk);} .dk .co{color:var(--lt);}
  .board.bad{animation:shake .32s;}
  @keyframes shake{25%{transform:translateX(-5px);}75%{transform:translateX(5px);}}

  .footer{margin-top:14px;display:flex;justify-content:space-between;align-items:center;}
  .hintbtn,.skip{background:none;border:none;font-size:12.5px;cursor:pointer;padding:6px 0;}
  .hintbtn{color:var(--muted);} .hintbtn:hover{color:var(--ink);}
  .skip{color:#565b6b;} .skip:hover{color:var(--muted);}

  .done{text-align:center;padding:24px 0 8px;animation:fade .5s both;}
  .check{font-size:42px;color:var(--good);} .done h2{margin:6px 0 2px;font-size:20px;}
  .done p{color:var(--muted);font-size:13px;margin:0 0 18px;}
  .row{display:flex;gap:10px;justify-content:center;}
  .btn{border:1px solid var(--line);background:#1c2030;color:var(--ink);border-radius:11px;
    padding:11px 18px;font-size:14px;font-weight:600;cursor:pointer;}
  .btn:hover{border-color:#39405a;} .btn.primary{background:var(--accent);color:#0e1014;border-color:transparent;}
  .streak{color:var(--muted);font-size:12px;margin-top:14px;}
</style>
</head>
<body>
  <!-- Cburnett piece set (CC BY-SA 3.0), inlined so file:// works offline -->
  <svg style="position:absolute;width:0;height:0;overflow:hidden" aria-hidden="true">__SPRITE__</svg>

  <div class="card" id="card">
    <div class="top"><span class="dot"></span><span class="kicker">Posture scan · Chess</span></div>
    <h1>Recalibrate</h1>
    <p class="sub">Sit tall, screen at eye level, one slow breath — then solve the position to dismiss.</p>
    <div id="game"></div>
  </div>

<script>
const PUZZLES = __PUZZLES__;
const SPRITE = {p:'p',n:'n',b:'b',r:'r',q:'q',k:'k'};
const $ = (s,r=document)=>r.querySelector(s);
const rand = n=>Math.floor(Math.random()*n);
const pick = a=>a[rand(a.length)];
const FILES='abcdefgh';

let streak=+(localStorage.getItem('ps_streak')||0);
let freeMode=false;

// ---- coordinates ----
const idx = sq => (8-(+sq[1]))*8 + (sq.charCodeAt(0)-97);   // 0=a8 .. 63=h1
const name = i => FILES[i%8] + (8-(i/8|0));
const colorOf = p => p ? (p===p.toUpperCase()?'w':'b') : '';

function parseFEN(fen){
  const [place,turn]=fen.split(' ');
  const b=new Array(64).fill('');
  let i=0;
  for(const ch of place){
    if(ch==='/') continue;
    if(ch>='1'&&ch<='8') i+=+ch;
    else b[i++]=ch;
  }
  return {b,turn};
}

// apply a UCI move in place (handles capture, promotion, castling, en passant)
function applyUci(b,uci){
  const from=idx(uci.slice(0,2)), to=idx(uci.slice(2,4)), promo=uci[4];
  const pc=b[from], low=pc.toLowerCase();
  if(low==='p' && (from%8)!==(to%8) && b[to]===''){          // en passant
    b[Math.floor(from/8)*8 + (to%8)]='';
  }
  if(low==='k' && Math.abs((to%8)-(from%8))===2){            // castling: move rook
    const row=Math.floor(from/8);
    if(to%8===6){ b[row*8+5]=b[row*8+7]; b[row*8+7]=''; }
    else        { b[row*8+3]=b[row*8+0]; b[row*8+0]=''; }
  }
  b[to]= promo ? (pc===pc.toUpperCase()?promo.toUpperCase():promo.toLowerCase()) : pc;
  b[from]='';
}

// ════════════ a single puzzle ════════════
function loadPuzzle(){
  const puz=pick(PUZZLES);
  const {b,turn}=parseFEN(puz.fen);
  const playerSide = turn==='w'?'b':'w';          // FEN side makes the setup move
  const orient = playerSide;                       // solver's side at the bottom
  const board=b.slice();
  let last=null, sel=null, expect=1, solved=false;

  const root=$('#game');
  root.innerHTML=`
    <div class="meta">
      <span class="goal">${puz.goal.replace(/Mate in (\d)/,'Mate in <b>$1</b>')}</span>
      <span class="turn">${playerSide==='w'?'White':'Black'} to move</span>
    </div>
    <div class="board" id="board"></div>
    <div class="footer">
      <button class="hintbtn" id="hint">Need a hint?</button>
      <span class="rating">lichess #${puz.id} · ${puz.rating}</span>
      <button class="skip" id="skip">Skip</button>
    </div>`;
  const boardEl=$('#board');

  function render(){
    boardEl.innerHTML='';
    const order=[...Array(64).keys()];
    if(orient==='b') order.reverse();
    order.forEach((i,disp)=>{
      const row=disp>>3, col=disp&7;
      const dark=((i>>3)+(i&7))%2===1;
      const sq=document.createElement('div');
      sq.className='sq '+(dark?'dk':'lt');
      sq.dataset.i=i;
      if(last && (i===last[0]||i===last[1])) sq.classList.add('last');
      if(i===sel) sq.classList.add('sel');
      const p=board[i];
      if(p){
        const ns='http://www.w3.org/2000/svg';
        const svg=document.createElementNS(ns,'svg');
        svg.setAttribute('viewBox','0 0 40 40'); svg.setAttribute('class','pc');
        const use=document.createElementNS(ns,'use');
        use.setAttribute('href','#'+colorOf(p)+p.toLowerCase());
        svg.appendChild(use); sq.appendChild(svg);
      }
      if(row===7){ const c=document.createElement('span'); c.className='co f'; c.textContent=name(i)[0]; sq.appendChild(c); }
      if(col===0){ const c=document.createElement('span'); c.className='co r'; c.textContent=name(i)[1]; sq.appendChild(c); }
      sq.onclick=()=>onClick(i);
      boardEl.appendChild(sq);
    });
  }

  function hop(i){ const el=boardEl.querySelector(`[data-i="${i}"]`); if(el){el.classList.add('hop'); setTimeout(()=>el.classList.remove('hop'),200);} }
  function wrong(){ boardEl.classList.add('bad'); setTimeout(()=>boardEl.classList.remove('bad'),320); }

  function play(uci){ applyUci(board,uci); last=[idx(uci.slice(0,2)),idx(uci.slice(2,4))]; render(); hop(last[1]); }

  function onClick(i){
    if(solved) return;
    const p=board[i];
    if(sel===null){
      if(p && colorOf(p)===playerSide){ sel=i; render(); }
      return;
    }
    if(i===sel){ sel=null; render(); return; }
    if(p && colorOf(p)===playerSide){ sel=i; render(); return; }  // reselect own piece
    // build candidate move
    let uci=name(sel)+name(i);
    const mover=board[sel];
    if(mover.toLowerCase()==='p' && (i<8||i>=56)) uci+='q';        // auto-queen
    const want=puz.moves[expect];
    const matches = uci===want || (want && uci.slice(0,4)===want.slice(0,4));
    sel=null;
    if(matches){
      play(want); expect++;
      if(expect>=puz.moves.length){ return finish(); }
      setTimeout(()=>{ play(puz.moves[expect]); expect++; if(expect>=puz.moves.length) finish(); },340);
    } else { render(); wrong(); }
  }

  function finish(){
    solved=true;
    if(freeMode){ setTimeout(loadPuzzle,650); return; }
    streak++; localStorage.setItem('ps_streak',streak); localStorage.setItem('ps_last',Date.now());
    showDone();
  }

  $('#hint').onclick=()=>{ const f=puz.moves[expect]?.slice(0,2); if(f){ sel=idx(f); render(); } };
  $('#skip').onclick=loadPuzzle;

  render();
  // opponent plays the setup move, then it's the solver's turn
  setTimeout(()=>play(puz.moves[0]), 480);
}

function showDone(){
  $('#game').innerHTML=`
    <div class="done">
      <div class="check">✓</div>
      <h2>Posture reset</h2>
      <p>Shoulders down, gaze long. Carry it back with you.</p>
      <div class="row">
        <button class="btn" onclick="window.close()">Close</button>
        <button class="btn primary" id="more">Keep playing</button>
      </div>
      <div class="streak">${streak} scan${streak===1?'':'s'} solved in a row</div>
    </div>`;
  $('#more').onclick=()=>{ freeMode=true; loadPuzzle(); };
}

loadPuzzle();
</script>
</body>
</html>
"""

out = (HTML
       .replace("__SPRITE__", sprite)
       .replace("__PUZZLES__", json.dumps(puzzles, separators=(",", ":"))))
(HERE / "scan.html").write_text(out)
print(f"wrote scan.html ({len(out)} bytes, {len(puzzles)} puzzles)")
