const { chromium } = require('playwright');
const N = 360, PAPER = '#efe7d6', DARK = '#0e0d0b', CREAM = '#f1e9d8';
const print = (o, stroke, cx, cy, R) => { const { seed, amp, lobes, jitter, count, w, gaps = [], band = 0, hole = 0.12 } = o;
  const C = Array.from({length:N}, (_, i) => { const t = i/N*Math.PI*2; return 0.5 + 0.26*Math.sin(lobes[0]*t+seed) + 0.16*Math.sin(lobes[1]*t+seed*2.1) + 0.09*Math.sin(lobes[2]*t+seed*0.7); });
  const inGap = a => gaps.some(([g0, g1]) => a >= g0 && a <= g1); let out = '';
  for (let k = 0; k < count; k++) { const f0 = k/(count-1); const f = band ? Math.min(1, f0 + band*Math.sin(f0*Math.PI*5)/5) : f0; let d = '', pen = false;
    for (let i = 0; i <= N; i++) { const ii = i % N, a = ii/N*Math.PI*2; if (inGap(a) && f > 0.25) { pen = false; continue; }
      const r = R*hole + f*R*0.62 + (C[ii]-0.5)*R*amp*f*(0.35+0.65*f) + R*jitter*Math.sin(ii*0.35+k*0.9)*f;
      d += (pen ? 'L' : 'M') + (cx+r*Math.cos(a-Math.PI/2)).toFixed(1)+','+(cy+r*Math.sin(a-Math.PI/2)).toFixed(1); pen = true; }
    out += `<path d="${d}" fill="none" stroke="${typeof stroke === 'function' ? stroke(f0) : stroke}" stroke-width="${w}" stroke-linecap="round"/>`; }
  return out; };
const noise = `url(&quot;data:image/svg+xml;utf8,<svg xmlns='http://www.w3.org/2000/svg' width='300' height='300'><filter id='n'><feTurbulence type='fractalNoise' baseFrequency='0.85' numOctaves='2' seed='7'/><feColorMatrix values='0 0 0 0 0.2  0 0 0 0 0.16  0 0 0 0 0.1  0 0 0 0.55 0'/></filter><rect width='300' height='300' filter='url(%23n)'/></svg>&quot;)`;
const head = `<head><link href="https://fonts.googleapis.com/css2?family=Unbounded:wght@500;800&family=JetBrains+Mono:wght@500;700&family=Space+Grotesk:wght@400;600&display=swap" rel="stylesheet"></head>`;
const types = [
  ['The Storyteller', '#1c2a4a', 215, { seed:0.9, amp:0.62, lobes:[3,7,13], jitter:0.02, count:24, w:1.7 }],
  ['The Spark', '#c63a1f', 14, { seed:5.3, amp:0.95, lobes:[6,11,19], jitter:0.03, count:22, w:1.6 }],
  ['The Anchor', '#1f5a45', 158, { seed:1.1, amp:0.22, lobes:[2,3,5], jitter:0.006, count:22, w:1.9 }],
];
const cell = (night, [name, ink, hue, o]) => { const bg = night ? DARK : PAPER; const line = night ? (f => `hsl(${hue},${hue===215?85:90}%,${58+f*18}%)`) : ink; const fg = night ? CREAM : ink;
  return `<div style="background:${bg};height:520px;position:relative;overflow:hidden">${night ? `<div style="position:absolute;inset:0;background:radial-gradient(circle at 50% 40%,hsla(${hue},70%,30%,.35) 0%,transparent 62%)"></div>` : `<div style="position:absolute;inset:0;background-image:${noise};opacity:.45;mix-blend-mode:multiply"></div>`}
  <svg width="400" height="400" style="position:absolute;top:14px;left:0;${night ? `filter:drop-shadow(0 0 7px hsla(${hue},95%,60%,.55))` : ''}">${print(o, line, 200, 200, 170)}</svg>
  <div style="position:absolute;left:24px;right:20px;bottom:22px;color:${fg}"><div style="font:700 12px 'JetBrains Mono';letter-spacing:3px;opacity:.65">${night ? 'NIGHT PRINT' : 'DAY PRINT'}</div><div style="font:800 23px Unbounded;margin-top:6px">${name}</div></div></div>`; };
const sheet1 = `<html>${head}<body style="margin:0;width:1260px;background:#000;padding:30px;box-sizing:border-box"><div style="display:grid;grid-template-columns:repeat(3,400px);gap:0">${types.map(t => cell(false, t)).join('')}${types.map(t => cell(true, t)).join('')}</div></body></html>`;

const icon = (night, hue, o, size) => `<div style="width:${size}px;height:${size}px;border-radius:${size*0.225}px;background:${night ? DARK : PAPER};position:relative;overflow:hidden;flex:none;box-shadow:0 10px 30px rgba(0,0,0,.5)">${night ? `<div style="position:absolute;inset:0;background:radial-gradient(circle,hsla(${hue},80%,35%,.45),transparent 70%)"></div>` : ''}<svg width="${size}" height="${size}" style="position:absolute;inset:0;${night ? `filter:drop-shadow(0 0 5px hsla(${hue},95%,60%,.6))` : ''}">${print({...o, count: 11, w: size/52}, night ? (f => `hsl(${hue},92%,${58+f*16}%)`) : '#1c2a4a', size/2, size/2, size*0.47)}</svg></div>`;
const O = { seed:0.9, amp:0.62, lobes:[3,7,13], jitter:0.02 };
const names = [['Voiceprint', 'VOICEPRINT: SEE YOUR VOICE', 'Plain and literal. Share "my voiceprint".'], ['Monoprint', 'MONOPRINT: SEE YOUR VOICE', 'An art term: a print made only once.'], ['Viva Voce', 'VIVA VOCE: SEE YOUR VOICE', 'Latin: "with the living voice".']];
const sheet2 = `<html>${head}<body style="margin:0;width:1000px;background:#17150f;padding:44px 44px 30px;box-sizing:border-box;color:${CREAM}">${names.map(([n, sub, why]) => `<div style="display:flex;gap:30px;align-items:center;padding:26px 0;border-bottom:1px solid #322e25">${icon(false, 30, O, 150)}${icon(true, 30, O, 150)}<div style="flex:1;min-width:0"><div style="font:800 54px Unbounded;letter-spacing:-1.5px;white-space:nowrap">${n}</div><div style="font:700 14px 'JetBrains Mono';letter-spacing:3px;color:#ffb347;margin-top:10px">${sub}</div><div style="font:400 20px 'Space Grotesk';color:#b9b1a2;margin-top:10px">${why}</div></div></div>`).join('')}<div style="font:500 13px 'JetBrains Mono';letter-spacing:2px;color:#7d766a;margin-top:20px">LEFT: DAY ICON (INK ON PAPER) · RIGHT: NIGHT ICON (GLOW ON BLACK)</div></body></html>`;
(async () => { const b = await chromium.launch();
  for (const [file, html, w] of [['inks-day-night.png', sheet1, 1260], ['names.png', sheet2, 1000]]) { const p = await b.newPage({ viewport: { width: w, height: 900 }, deviceScaleFactor: 1.6 }); await p.setContent(html, { waitUntil: 'networkidle', timeout: 25000 }).catch(()=>{}); await p.evaluate(() => document.fonts.ready); await p.screenshot({ path: file, fullPage: true }); await p.close(); }
  await b.close(); })();
