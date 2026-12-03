const { chromium } = require('playwright');
const N = 360, PAPER = '#efe7d6', INK = '#1c2a4a', RED = '#c8402f';
const print = (o, cx, cy, R) => { const { seed, amp, lobes, jitter, count, w, gaps = [], band = 0, hole = 0.12 } = o;
  const C = Array.from({length:N}, (_, i) => { const t = i/N*Math.PI*2; return 0.5 + 0.26*Math.sin(lobes[0]*t+seed) + 0.16*Math.sin(lobes[1]*t+seed*2.1) + 0.09*Math.sin(lobes[2]*t+seed*0.7); });
  const inGap = a => gaps.some(([g0, g1]) => a >= g0 && a <= g1); let out = '';
  for (let k = 0; k < count; k++) { const f0 = k/(count-1); const f = band ? Math.min(1, f0 + band*Math.sin(f0*Math.PI*5)/5) : f0; let d = '', pen = false;
    for (let i = 0; i <= N; i++) { const ii = i % N, a = ii/N*Math.PI*2; if (inGap(a) && f > 0.25) { pen = false; continue; }
      const r = R*hole + f*R*0.62 + (C[ii]-0.5)*R*amp*f*(0.35+0.65*f) + R*jitter*Math.sin(ii*0.35+k*0.9)*f;
      d += (pen ? 'L' : 'M') + (cx+r*Math.cos(a-Math.PI/2)).toFixed(1)+','+(cy+r*Math.sin(a-Math.PI/2)).toFixed(1); pen = true; }
    out += `<path d="${d}" fill="none" stroke="${INK}" stroke-width="${w}" stroke-linecap="round"/>`; }
  return out; };
// Eight simulated people who would all be typed "The Storyteller": unhurried pace, lots of pitch movement, few fillers.
const people = [
  ['deep, slow, deliberate', { seed:0.9, amp:0.62, lobes:[3,7,13], jitter:0.02, count:26, w:2.1 }],
  ['light voice, quick to rise', { seed:2.4, amp:0.78, lobes:[4,6,11], jitter:0.012, count:15, w:1.1, hole:0.18 }],
  ['long dramatic pauses', { seed:4.7, amp:0.66, lobes:[2,5,9], jitter:0.015, count:22, w:1.6, gaps:[[0.5,0.78],[3.3,3.55]] }],
  ['builds to loud moments', { seed:1.7, amp:0.58, lobes:[3,5,12], jitter:0.02, count:28, w:1.9, band:1 }],
  ['sing-song, very melodic', { seed:3.5, amp:0.9, lobes:[5,8,10], jitter:0.01, count:20, w:1.5 }],
  ['warm and even, gentle swells', { seed:5.9, amp:0.48, lobes:[2,4,7], jitter:0.008, count:24, w:1.7 }],
  ['one big swoop mid-sentence', { seed:0.2, amp:0.84, lobes:[1,3,8], jitter:0.018, count:22, w:1.6 }],
  ['soft start, strong finish', { seed:2.95, amp:0.7, lobes:[4,7,15], jitter:0.024, count:18, w:1.4, band:0.7, gaps:[[5.2,5.34]] }],
];
const noise = `url(&quot;data:image/svg+xml;utf8,<svg xmlns='http://www.w3.org/2000/svg' width='300' height='300'><filter id='n'><feTurbulence type='fractalNoise' baseFrequency='0.85' numOctaves='2' seed='7'/><feColorMatrix values='0 0 0 0 0.2  0 0 0 0 0.16  0 0 0 0 0.1  0 0 0 0.55 0'/></filter><rect width='300' height='300' filter='url(%23n)'/></svg>&quot;)`;
const html = `<html><head><link href="https://fonts.googleapis.com/css2?family=Unbounded:wght@800&family=JetBrains+Mono:wght@500;700&display=swap" rel="stylesheet"></head><body style="margin:0;width:820px;background:#0e0d0b;padding:28px 30px 30px;box-sizing:border-box"><div style="font:800 30px Unbounded;color:#f1e9d8;margin-bottom:6px">Eight Storytellers</div><div style="font:700 12px 'JetBrains Mono';letter-spacing:2.5px;color:#ffb347;margin-bottom:22px">SAME TYPE · SAME INK · EIGHT DIFFERENT VOICES (SIMULATED)</div><div style="display:grid;grid-template-columns:1fr 1fr;gap:18px">${people.map(([s, o], i) => `<div style="background:${PAPER};height:400px;position:relative;overflow:hidden"><div style="position:absolute;inset:0;background-image:${noise};opacity:.45;mix-blend-mode:multiply"></div><svg width="371" height="330" style="position:absolute;top:6px;left:0">${print(o, 185, 165, 142)}</svg><div style="position:absolute;left:18px;right:14px;bottom:14px;color:${INK}"><div style="font:700 11px 'JetBrains Mono';letter-spacing:2px">Nº ${String(i+1).padStart(4,'0')} · THE STORYTELLER</div><div style="font:700 11.5px 'JetBrains Mono';letter-spacing:1px;color:${RED};margin-top:4px">${s.toUpperCase()}</div></div></div>`).join('')}</div></body></html>`;
(async () => { const b = await chromium.launch(); const p = await b.newPage({ viewport: { width: 820, height: 1000 }, deviceScaleFactor: 2 }); await p.setContent(html, { waitUntil: 'networkidle', timeout: 25000 }).catch(()=>{}); await p.evaluate(() => document.fonts.ready); await p.screenshot({ path: 'eight-storytellers.png', fullPage: true }); await b.close(); })();
