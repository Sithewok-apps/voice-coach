// Mock of a LOW-score results screen for the ad (1080x2340), app fonts and colours, ring print drawn by prints.js.
const {d64,here,chromium}=require('./cards.js');
const {printSVG}=require('./prints.js');
const path=require('path'),F=path.resolve(here,'../../VoiceCoach/Fonts');
const css=`
@font-face{font-family:PF;src:url(${d64(F+'/PlayfairDisplay-Bold.ttf','font/ttf')})}
@font-face{font-family:PFI;src:url(${d64(F+'/PlayfairDisplay-BoldItalic.ttf','font/ttf')})}
@font-face{font-family:SG;src:url(${d64(F+'/SpaceGrotesk-Regular.ttf','font/ttf')})}
@font-face{font-family:SGB;src:url(${d64(F+'/SpaceGrotesk-SemiBold.ttf','font/ttf')})}
@font-face{font-family:JB;src:url(${d64(F+'/JetBrainsMono-Medium.ttf','font/ttf')})}
*{margin:0;padding:0;box-sizing:border-box}
body{width:1080px;height:2340px;overflow:hidden;font-family:SG;color:#ece6f5;background:radial-gradient(1100px 1200px at 50% 38%,#3a1f22 0%,#1a1020 55%,#0b0818 100%)}
.bar{height:250px;background:#08070f;display:flex;align-items:flex-end;padding:0 46px 26px}
.close{font-family:SGB;font-size:46px;color:#f472b6;background:#25222f;border-radius:40px;padding:22px 40px}
.tiles{display:grid;grid-template-columns:repeat(3,1fr);gap:22px;padding:44px 46px 0}
.t{background:#13101f;border:1px solid #2c2540;border-radius:34px;padding:30px 10px 24px;text-align:center}
.t .v{font-family:PF;font-size:88px;line-height:1}.t .v small{font-family:SG;font-size:30px;color:#8a80a6}
.t .k{margin-top:12px;font-family:JB;font-size:28px;letter-spacing:5px;color:#b3a9cc}
.t.score .v{color:#f472b6}
.print{display:flex;justify-content:center;margin-top:40px}
.label{margin:40px 46px 0;font-family:JB;font-size:40px;letter-spacing:12px;color:#a49ac4}
.name{margin:18px 46px 0;font-family:PFI;font-size:118px;line-height:1.05;color:#f6efe2}
.desc{margin:26px 46px 0;font-size:46px;line-height:1.45;color:#cfc6e4}
.tip{margin:34px 46px 0;font-family:SGB;font-size:44px;line-height:1.35;color:#fff}`;
const tiles=[['score','23','SCORE'],['','12','PACE'],['','8','FILLERS'],['','19','EXPRESSION'],['','31','STEADINESS'],['','22','CLARITY']];
const html=`<html><head><style>${css}</style></head><body>
<div class="bar"><div class="close">Close</div></div>
<div class="tiles">${tiles.map(t=>`<div class="t ${t[0]}"><div class="v">${t[1]}<small> /100</small></div><div class="k">${t[2]}</div></div>`).join('')}</div>
<div class="print">${printSVG(4242,'#fde68a','#f97316',820)}</div>
<div class="label">YOUR VOICE IS</div>
<div class="name">The Rollercoaster</div>
<div class="desc">Up, down and all over the place. This take had a lot of stops along the way.</div>
<div class="tip">Everyone starts somewhere. Pick one tip and try again.</div>
</body></html>`;
(async()=>{const b=await chromium.launch(),p=await b.newPage({viewport:{width:1080,height:2340}});
await p.setContent(html);await p.evaluate(()=>document.fonts.ready);await p.waitForTimeout(200);
await p.screenshot({path:here+'/results-low-mock.png'});await b.close();})();
