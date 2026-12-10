// Renders mock-up Hall of Shame cards (1080x1350) with Playwright. Run: node cards.js
const { chromium } = require('playwright');
const path = require('path');
const F = path.resolve(__dirname, '../../VoiceCoach/Fonts');
const here = __dirname;
const fs=require('fs');
const d64=(p,t)=>`data:${t};base64,`+fs.readFileSync(p).toString('base64');
const cards = [
  { file:'hostilia', who:'Hostilia', stamp:"HOSTILIA'S<br>FAVOURITE", stampColor:'#f472b6', verdict:'Rated: <i>delicious.</i>', sub:'“Do it again. I want to watch twice.”', stats:[['UMS','22'],['FREEZES','3'],['LONGEST PAUSE','6.4 s'],['SCORE','31']], n:'0042' },
  { file:'chihuahua', who:'The Chihuahua', stamp:'🐾<br>GRRR', stampColor:'#f59e0b', verdict:'Worse than the <i>vacuum cleaner.</i>', sub:'4 out of 5 on his scale. Only the vet is worse.', stats:[['UMS','17'],['FREEZES','2'],['PACE','slow'],['SCORE','38']], n:'0057' },
  { file:'clown', who:'The Clown', stamp:'HONK<br>HONK', stampColor:'#ef4444', verdict:'Two honks. <i>Sadder than a popped balloon animal.</i>', sub:'Flat voice detected for 41 seconds.', stats:[['UMS','9'],['FLAT','41 s'],['FREEZES','1'],['SCORE','44']], n:'0063' },
  { file:'critic', who:'The Critic', stamp:'★½', stampColor:'#e5e7eb', verdict:'Half a star. <i>Would not attend again.</i>', sub:'“Rushed. Breathless. Forgettable.”', stats:[['PACE','212 wpm'],['UMS','6'],['PAUSES','0'],['SCORE','47']], n:'0071' },
  { file:'coach', who:'The Coach', stamp:'PENALTY', stampColor:'#22c55e', verdict:'Ten laps. <i>Practice is at 6 a.m.</i>', sub:'Longest pause: 9 seconds. He timed it.', stats:[['LONGEST PAUSE','9.0 s'],['FREEZES','4'],['UMS','12'],['SCORE','35']], n:'0088' },
  { file:'grandmother', who:'The Grandmother', stamp:'BLESS<br>YOUR<br>HEART', stampColor:'#c4b5fd', verdict:'Oh, sweetheart. <i>Speak up.</i>', sub:'Quieter than her knitting needles.', stats:[['VOLUME','low'],['UMS','5'],['FREEZES','1'],['SCORE','52']], n:'0094' },
  { file:'judge', who:'The Judge', stamp:'GUILTY', stampColor:'#eab308', verdict:'Guilty of <i>eleven ums.</i>', sub:'Sentenced to one more take.', stats:[['UMS','11'],['FREEZES','2'],['DIPS','6'],['SCORE','41']], n:'0101' },
  { file:'heckler', who:'The Heckler', stamp:'HA!', stampColor:'#a3e635', verdict:'Laughed at the pause. <i>Then the next one.</i>', sub:'He laughed for longer than you spoke.', stats:[['PAUSES','7'],['LONGEST','5.2 s'],['UMS','14'],['SCORE','29']], n:'0117' },
  { file:'knowitall', who:'The Know-It-All', stamp:'WELL,<br>ACTUALLY', stampColor:'#2dd4bf', verdict:'Actually, <i>he could say it better.</i>', sub:'He has notes. Seven pages of them.', stats:[['FLAT','28 s'],['UMS','9'],['VOLUME','low'],['SCORE','46']], n:'0123' },
];
const css = `
@font-face{font-family:PF;src:url(${d64(F+'/PlayfairDisplay-Bold.ttf','font/ttf')})}
@font-face{font-family:PFI;src:url(${d64(F+'/PlayfairDisplay-BoldItalic.ttf','font/ttf')})}
@font-face{font-family:SG;src:url(${d64(F+'/SpaceGrotesk-Regular.ttf','font/ttf')})}
@font-face{font-family:SGB;src:url(${d64(F+'/SpaceGrotesk-SemiBold.ttf','font/ttf')})}
@font-face{font-family:JB;src:url(${d64(F+'/JetBrainsMono-Bold.ttf','font/ttf')})}
*{margin:0;padding:0;box-sizing:border-box}
body{width:1080px;height:1350px;background:#0d0726;color:#f4efff;font-family:SG;overflow:hidden}
.card{position:relative;width:1080px;height:1350px;padding:56px 64px;background:radial-gradient(900px 600px at 50% 0%,#2a1366 0%,#0d0726 70%)}
.top{display:flex;justify-content:space-between;font-family:JB;font-size:24px;letter-spacing:5px;color:#b9a6ff}
.top b{color:#f472b6}
.photo{position:relative;margin-top:34px;height:620px;border-radius:28px;overflow:hidden;box-shadow:0 30px 80px rgba(0,0,0,.55)}
.photo img{width:100%;height:100%;object-fit:cover;object-position:center 30%}
.photo:after{content:'';position:absolute;inset:0;background:linear-gradient(180deg,rgba(13,7,38,0) 55%,rgba(13,7,38,.85) 100%)}
.who{position:absolute;left:30px;bottom:24px;z-index:2;font-family:JB;font-size:26px;letter-spacing:6px;text-transform:uppercase;color:#fff}
.stamp{position:absolute;right:36px;top:470px;z-index:3;width:250px;height:250px;border-radius:50%;border:8px double var(--c);color:var(--c);
 display:flex;align-items:center;justify-content:center;text-align:center;font-family:JB;font-size:34px;line-height:1.15;letter-spacing:3px;transform:rotate(-14deg);
 background:rgba(13,7,38,.55);opacity:.95;mix-blend-mode:normal;box-shadow:0 0 0 4px rgba(0,0,0,.15) inset}
.verdict{margin-top:44px;font-family:PF;font-size:72px;line-height:1.05;letter-spacing:-1px}
.verdict i{font-family:PFI;font-style:normal;background:linear-gradient(90deg,#a78bfa,#f472b6);-webkit-background-clip:text;color:transparent}
.sub{margin-top:18px;font-size:30px;color:#cbbcf5}
.stats{position:absolute;left:64px;right:64px;bottom:150px;display:flex;gap:14px}
.stat{flex:1;border:1px solid rgba(185,166,255,.35);border-radius:18px;padding:16px 14px;text-align:center}
.stat .k{font-family:JB;font-size:17px;letter-spacing:3px;color:#a493d8}
.stat .v{margin-top:6px;font-family:SGB;font-size:40px}
.foot{position:absolute;left:64px;right:64px;bottom:52px;display:flex;align-items:center;justify-content:space-between}
.brand{display:flex;align-items:center;gap:18px;font-family:PF;font-size:40px}
.brand img{width:64px;height:64px;border-radius:14px}
.cta{font-family:JB;font-size:20px;letter-spacing:3px;color:#b9a6ff;text-align:right}
`;
function html(c){
  return `<html><head><style>${css}</style></head><body><div class="card">
  <div class="top"><span>HALL OF <b>SHAME</b></span><span>Nº ${c.n}</span></div>
  <div class="photo"><img src="${d64(here+'/'+c.file+'.png','image/png')}"><div class="who">${c.who}</div></div>
  <div class="stamp" style="--c:${c.stampColor}">${c.stamp}</div>
  <div class="verdict">${c.verdict}</div>
  <div class="sub">${c.sub}</div>
  <div class="stats">${c.stats.map(s=>`<div class="stat"><div class="k">${s[0]}</div><div class="v">${s[1]}</div></div>`).join('')}</div>
  <div class="foot"><div class="brand"><img src="${d64(here+'/butterfly.png','image/png')}">Stage Fright</div><div class="cta">GET ROASTED<br>ON THE APP STORE</div></div>
  </div></body></html>`;
}
if(require.main===module)(async()=>{
  const b=await chromium.launch(); const p=await b.newPage({viewport:{width:1080,height:1350},deviceScaleFactor:1});
  for(const c of cards){ await p.setContent(html(c),{waitUntil:'load'}); await p.evaluate(()=>document.fonts.ready); await p.waitForTimeout(300); await p.screenshot({path:`${here}/card-${c.file}.png`}); }
  await b.close();
})();
module.exports={cards,css,html,d64,here,chromium};
