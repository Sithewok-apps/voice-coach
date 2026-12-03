const { chromium } = require('playwright');
const N = 360, INK = '#1c2a4a', RED = '#c8402f', PAPER = '#efe7d6';
// A simulated voice: pitch movement (amp), how fast it changes (lobes), jitter, pauses (gaps), loudness swings (band), weight (deep/soft)
const print = (o) => { const { seed, amp, lobes, jitter, count, w, gaps = [], band = 0, hole = 0.12 } = o; const R = 150, cx = 190, cy = 175;
  const C = Array.from({length:N}, (_, i) => { const t = i/N*Math.PI*2; return 0.5 + 0.26*Math.sin(lobes[0]*t+seed) + 0.16*Math.sin(lobes[1]*t+seed*2.1) + 0.09*Math.sin(lobes[2]*t+seed*0.7); });
  const inGap = a => gaps.some(([g0, g1]) => a >= g0 && a <= g1);
  let out = '';
  for (let k = 0; k < count; k++) { const f0 = k/(count-1); const f = band ? Math.min(1, f0 + band*Math.sin(f0*Math.PI*5)/5) : f0; let d = '', pen = false;
    for (let i = 0; i <= N; i++) { const ii = i % N, a = ii/N*Math.PI*2; if (inGap(a) && f > 0.25) { pen = false; continue; }
      const r = R*hole + f*R*0.62 + (C[ii]-0.5)*R*amp*f*(0.35+0.65*f) + R*jitter*Math.sin(ii*0.35+k*0.9)*f;
      d += (pen ? 'L' : 'M') + (cx+r*Math.cos(a-Math.PI/2)).toFixed(1)+','+(cy+r*Math.sin(a-Math.PI/2)).toFixed(1); pen = true; }
    out += `<path d="${d}" fill="none" stroke="${INK}" stroke-width="${w}" stroke-linecap="round"/>`; }
  return out; };
const voices = [
  ['Calm and steady', 'slow pace · even pitch · few pauses', { seed:1.1, amp:0.18, lobes:[2,3,5], jitter:0.004, count:20, w:1.7 }],
  ['Lively and expressive', 'fast pace · big pitch swings', { seed:0.9, amp:1.0, lobes:[5,9,17], jitter:0.03, count:24, w:1.5 }],
  ['Thoughtful, with pauses', 'medium pace · long pauses', { seed:2.6, amp:0.5, lobes:[3,4,9], jitter:0.012, count:22, w:1.6, gaps:[[0.9,1.15],[2.7,3.0],[4.6,4.8]] }],
  ['Soft and light', 'quiet · gentle movement', { seed:4.0, amp:0.38, lobes:[3,7,11], jitter:0.01, count:11, w:1.0, hole:0.2 }],
  ['Big and dynamic', 'loud · volume rises and falls', { seed:3.2, amp:0.62, lobes:[4,6,13], jitter:0.018, count:30, w:2.2, band:1 }],
  ['Quick and clipped', 'very fast · short phrases', { seed:5.3, amp:0.55, lobes:[9,14,23], jitter:0.035, count:18, w:1.4, gaps:[[1.9,2.0],[3.9,4.0],[5.6,5.7]] }],
];
const noise = `url(&quot;data:image/svg+xml;utf8,<svg xmlns='http://www.w3.org/2000/svg' width='300' height='300'><filter id='n'><feTurbulence type='fractalNoise' baseFrequency='0.85' numOctaves='2' seed='7'/><feColorMatrix values='0 0 0 0 0.2  0 0 0 0 0.16  0 0 0 0 0.1  0 0 0 0.55 0'/></filter><rect width='300' height='300' filter='url(%23n)'/></svg>&quot;)`;
const html = `<html><head><link href="https://fonts.googleapis.com/css2?family=Unbounded:wght@800&family=JetBrains+Mono:wght@500;700&display=swap" rel="stylesheet"></head><body style="margin:0;width:820px;background:#0e0d0b;padding:30px 30px 34px;box-sizing:border-box"><div style="display:grid;grid-template-columns:1fr 1fr;gap:20px">${voices.map(([t, s, o]) => `<div style="background:${PAPER};height:440px;position:relative;overflow:hidden"><div style="position:absolute;inset:0;background-image:${noise};opacity:.45;mix-blend-mode:multiply"></div><svg width="380" height="350" style="position:absolute;top:8px;left:0">${print(o)}</svg><div style="position:absolute;left:20px;right:16px;bottom:16px;color:${INK}"><div style="font:800 19px Unbounded">${t}</div><div style="font:700 11.5px 'JetBrains Mono';letter-spacing:1.5px;color:${RED};margin-top:5px">${s.toUpperCase()}</div></div></div>`).join('')}</div></body></html>`;
(async () => { const b = await chromium.launch(); const p = await b.newPage({ viewport: { width: 820, height: 1440 }, deviceScaleFactor: 2 }); await p.setContent(html, { waitUntil: 'networkidle', timeout: 25000 }).catch(()=>{}); await p.evaluate(() => document.fonts.ready); await p.screenshot({ path: 'print-range.png', fullPage: true }); await b.close(); })();
