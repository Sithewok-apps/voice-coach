// Mock-up: Hall of Shame card, trading-card shape. LAND=1 renders landscape (7:5), voice print as corner seal.
const {cards,d64,here,chromium}=require('./cards.js');
const {printSVG,tint}=require('./prints.js');
const path=require('path'),F=path.resolve(here,'../../VoiceCoach/Fonts');
const LAND=process.env.LAND==='1';const W=LAND?1512:1080,H=LAND?1080:1512;const tag=LAND?'wide':'tall';
const css=`
@font-face{font-family:PF;src:url(${d64(F+'/PlayfairDisplay-Bold.ttf','font/ttf')})}
@font-face{font-family:PFI;src:url(${d64(F+'/PlayfairDisplay-BoldItalic.ttf','font/ttf')})}
@font-face{font-family:SG;src:url(${d64(F+'/SpaceGrotesk-Regular.ttf','font/ttf')})}
@font-face{font-family:SGB;src:url(${d64(F+'/SpaceGrotesk-SemiBold.ttf','font/ttf')})}
@font-face{font-family:JB;src:url(${d64(F+'/JetBrainsMono-Bold.ttf','font/ttf')})}
*{margin:0;padding:0;box-sizing:border-box}
body{width:${W}px;height:${H}px;background:#08041a;font-family:SG;color:#f4efff;overflow:hidden}
.card{position:absolute;inset:0;border-radius:36px;padding:34px;background:linear-gradient(160deg,var(--c),#2a1366 55%,var(--c))}
.inner{position:relative;height:100%;border-radius:22px;background:radial-gradient(900px 700px at 50% 0%,#2a1366,#0d0726 70%);padding:40px 46px;overflow:hidden}
.top{display:flex;justify-content:space-between;align-items:center;font-family:JB;font-size:24px;letter-spacing:5px;color:#b9a6ff;height:60px}
.top b{color:#f472b6}
.seal{position:absolute;right:40px;top:26px;z-index:4;width:180px;height:180px;border-radius:50%;background:radial-gradient(#1a0d3d,#0d0726);
 box-shadow:0 0 0 4px var(--c),0 12px 30px rgba(0,0,0,.6);display:flex;align-items:center;justify-content:center}
.photo{position:relative;margin-top:24px;height:820px;border-radius:18px;overflow:hidden;border:3px solid rgba(255,255,255,.12)}
.photo img{width:100%;height:100%;object-fit:cover;object-position:center 28%}
.banner{position:absolute;left:-6px;bottom:30px;z-index:3;background:var(--c);color:#0d0726;font-family:JB;font-size:30px;letter-spacing:6px;padding:14px 34px 14px 40px;
 clip-path:polygon(0 0,100% 0,94% 100%,0 100%);text-transform:uppercase}
.stamp{position:absolute;right:30px;bottom:30px;z-index:3;width:210px;height:210px;border-radius:50%;border:7px double var(--c);color:var(--c);display:flex;align-items:center;justify-content:center;
 text-align:center;font-family:JB;font-size:26px;line-height:1.15;letter-spacing:2px;transform:rotate(-14deg);padding:18px;background:rgba(13,7,38,.6)}
.verdict{margin-top:36px;font-family:PF;font-size:66px;line-height:1.05;letter-spacing:-1px}
.verdict i{font-family:PFI;font-style:normal;background:linear-gradient(90deg,#a78bfa,#f472b6);-webkit-background-clip:text;color:transparent}
.sub{margin-top:14px;font-size:28px;color:#cbbcf5}
.stats{position:absolute;left:46px;right:46px;bottom:118px;display:flex;gap:12px}
.stat{flex:1;border:1px solid rgba(185,166,255,.35);border-radius:16px;padding:14px 10px;text-align:center}
.stat .k{font-family:JB;font-size:16px;letter-spacing:3px;color:#a493d8}.stat .v{margin-top:4px;font-family:SGB;font-size:38px}
.foot{position:absolute;left:46px;right:46px;bottom:36px;display:flex;align-items:center;justify-content:space-between}
.brand{display:flex;align-items:center;gap:16px;font-family:PF;font-size:36px}.brand img{width:56px;height:56px;border-radius:12px}
.cta{font-family:JB;font-size:18px;letter-spacing:3px;color:#b9a6ff;text-align:right}`
+(LAND?`
.inner{padding:40px 46px 40px 690px}
.photo{position:absolute;left:40px;top:40px;bottom:40px;width:620px;height:auto;margin:0}
.top{height:auto;margin-top:30px}
.seal{top:30px;right:36px}
.verdict{margin-top:120px;font-size:84px;max-width:560px}
.sub{font-size:32px;margin-top:22px;max-width:520px}
.photo .stamp{display:none}
.stampR{display:flex;position:absolute;right:70px;bottom:250px;width:230px;height:230px;font-size:30px}
.stats{left:690px}
.foot{left:690px}`:'');
function html(c,i){const [a,b]=tint[c.file];const col=c.stampColor;
 return `<html><head><style>${css}</style></head><body><div class="card" style="--c:${col}"><div class="inner">
 <div class="top"><span>HALL OF <b>SHAME</b> · Nº ${c.n}</span></div>
 <div class="seal">${printSVG(1000+cards.indexOf(c)*77,a,b,160)}</div>
 <div class="photo"><img src="${d64(here+'/'+c.file+'.png','image/png')}"><div class="banner">${c.who}</div><div class="stamp">${c.stamp}</div></div>
 ${LAND?`<div class="stamp stampR">${c.stamp}</div>`:""}<div class="verdict">${c.verdict}</div><div class="sub">${c.sub}</div>
 <div class="stats">${c.stats.map(s=>`<div class="stat"><div class="k">${s[0]}</div><div class="v">${s[1]}</div></div>`).join('')}</div>
 <div class="foot"><div class="brand"><img src="${d64(here+'/butterfly.png','image/png')}">Stage Fright</div><div class="cta">GET ROASTED<br>ON THE APP STORE</div></div>
 </div></div></body></html>`;}
(async()=>{const br=await chromium.launch(),p=await br.newPage({viewport:{width:W,height:H}});
 const pick=LAND?cards:cards.filter(c=>['hostilia','chihuahua','clown'].includes(c.file));
 for(const [i,c] of pick.entries()){await p.setContent(html(c,i));await p.evaluate(()=>document.fonts.ready);await p.waitForTimeout(200);await p.screenshot({path:`${here}/${tag}-${c.file}.png`,omitBackground:true});}
 await br.close();})();
