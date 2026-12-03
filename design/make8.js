const { chromium } = require('playwright');
const DARK = '#0e0d0b', CREAM = '#f1e9d8', AMBER = '#ffb347', RED = '#c8402f';
// one ink-drawn eye: w = width, open 0..1, gaze (-1..1, -1..1), tone
const eye = (cx, cy, w, open, gx, gy, col, op) => { const h = w*0.36*open; const top = `M${cx-w/2},${cy} Q${cx},${cy-h*2} ${cx+w/2},${cy}`; const bot = `M${cx-w/2},${cy} Q${cx},${cy+h*1.5} ${cx+w/2},${cy}`;
  const ir = w*0.17, ix = cx + gx*w*0.16, iy = cy + gy*h*0.35 - h*0.12; const id = 'c' + Math.round(cx) + '_' + Math.round(cy);
  return `<g opacity="${op}"><clipPath id="${id}"><path d="${top} Q${cx},${cy+h*1.5} ${cx-w/2},${cy}Z"/></clipPath>${open > 0.18 ? `<g clip-path="url(#${id})"><circle cx="${ix}" cy="${iy}" r="${ir}" fill="none" stroke="${col}" stroke-width="2"/><circle cx="${ix}" cy="${iy}" r="${ir*0.45}" fill="${col}"/></g>` : ''}<path d="${top}" fill="none" stroke="${col}" stroke-width="2.4" stroke-linecap="round"/><path d="${bot}" fill="none" stroke="${col}" stroke-width="1.6" stroke-linecap="round"/></g>`; };
const pair = (cx, cy, w, open, gx, gy, col, op) => eye(cx - w*0.72, cy, w, open, gx, gy, col, op) + eye(cx + w*0.72, cy, w, open, gx, gy, col, op);
// rows of an audience: far rows smaller and dimmer
const rows = [[250, 5, 30, .38], [340, 4, 40, .55], [450, 4, 52, .78]];
const away = new Set(['1-2', '2-0', '3-1']), sleepy = new Set(['0-3', '2-3']);
let faces = '';
rows.forEach(([y, n, w, op], r) => { for (let i = 0; i < n; i++) { const x = 300 + (i - (n-1)/2) * (w*4.0) + (r % 2 ? w*0.6 : 0); const key = r + '-' + i;
  if (away.has(key)) faces += pair(x, y, w, 0.75, (i % 2 ? 1 : -1), 0.9, '#8d8679', op*0.8);
  else if (sleepy.has(key)) faces += pair(x, y, w, 0.14, 0, 0, '#8d8679', op*0.8);
  else faces += pair(x, y, w, 1, 0, 0.15, CREAM, op); } });
const N = 240, C = Array.from({length:N}, (_, i) => { const t = i/N*Math.PI*2; return 0.5 + 0.24*Math.sin(3*t+0.9) + 0.15*Math.sin(7*t+1.9) + 0.09*Math.sin(13*t+0.6); });
const ribbons = Array.from({length:12}, (_, k) => { const f = k/11; const M = 80; const pts = Array.from({length:M+1}, (_, j) => { const x = 40 + j/120*520; const idx = Math.floor(j/120*(N-1)); const y = 70 - (C[idx]-0.5)*90*(1-Math.abs(f-0.5)*1.5) + (f-0.5)*56 + 4*Math.sin(j*0.12+k*0.6); return x.toFixed(1)+','+y.toFixed(1); }); return `<path d="M${pts.join('L')}" fill="none" stroke="hsl(${18+f*26},100%,${58+10*Math.sin(k)}%)" stroke-width="2" opacity="${(0.25+0.7*(1-Math.abs(f-0.5)*2)).toFixed(2)}" stroke-linecap="round"/>`; }).join('');
const mono = `font-family:'JetBrains Mono',monospace`, disp = `font-family:Unbounded,Inter`;
const html = `<html><head><link href="https://fonts.googleapis.com/css2?family=Unbounded:wght@500;800&family=JetBrains+Mono:wght@500;700&family=Space+Grotesk:wght@400;600&display=swap" rel="stylesheet"></head><body style="margin:0;width:600px;height:1300px;background:${DARK};color:${CREAM};position:relative;overflow:hidden">
<div style="position:absolute;inset:0;background:radial-gradient(ellipse at 50% 34%,#2b1a0d 0%,${DARK} 62%)"></div>
<div style="position:absolute;top:84px;left:40px;right:40px;display:flex;justify-content:space-between;${mono};font-size:14px;letter-spacing:3px"><span style="color:#8d8679">THE ROOM · 13 WATCHING</span><span style="color:${RED}">● LIVE 00:41</span></div>
<div style="position:absolute;top:128px;left:40px;${mono};font-size:13px;letter-spacing:3px;color:${AMBER}">2 LOOKING AWAY · 2 DRIFTING OFF</div>
<svg width="600" height="560" style="position:absolute;top:130px;left:0">${faces}</svg>
<div style="position:absolute;left:40px;right:40px;top:742px;font:400 25px/1.5 'Space Grotesk'"><span style="color:#6f695e">So the first thing I learned was that nobody reads the manual,</span> <span style="color:${CREAM}">and the second thing was that I hadn't either.</span></div>
<svg width="600" height="150" style="position:absolute;top:900px;left:0;filter:drop-shadow(0 0 8px rgba(255,150,60,.5))">${ribbons}<line x1="387" y1="10" x2="387" y2="130" stroke="${CREAM}" stroke-width="1.5" opacity=".7"/></svg>
<div style="position:absolute;left:0;right:0;top:1070px;display:flex;justify-content:center"><div style="width:100px;height:100px;border:3px solid ${CREAM};display:flex;align-items:center;justify-content:center"><div style="width:36px;height:36px;background:${RED}"></div></div></div>
<div style="position:absolute;left:0;right:0;top:1196px;text-align:center;${mono};font-size:13px;letter-spacing:3px;color:#8d8679">WIN THEM BACK</div></body></html>`;
(async () => { const b = await chromium.launch(); const p = await b.newPage({ viewport: { width: 600, height: 1300 }, deviceScaleFactor: 2 }); await p.setContent(html, { waitUntil: 'networkidle', timeout: 25000 }).catch(()=>{}); await p.evaluate(() => document.fonts.ready); await p.screenshot({ path: 'the-room.png' }); await b.close(); })();
