// Background for the ad's Room scene: the recording screen with an empty 4x3 grid (clips are overlaid by ffmpeg).
const {d64,here,chromium}=require('./cards.js');
const path=require('path'),F=path.resolve(here,'../../VoiceCoach/Fonts');
const css=`
@font-face{font-family:PF;src:url(${d64(F+'/PlayfairDisplay-Bold.ttf','font/ttf')})}
@font-face{font-family:SG;src:url(${d64(F+'/SpaceGrotesk-Regular.ttf','font/ttf')})}
@font-face{font-family:SGB;src:url(${d64(F+'/SpaceGrotesk-SemiBold.ttf','font/ttf')})}
@font-face{font-family:JB;src:url(${d64(F+'/JetBrainsMono-Medium.ttf','font/ttf')})}
*{margin:0;padding:0;box-sizing:border-box}
body{width:1080px;height:2340px;overflow:hidden;font-family:SG;color:#f1ecfa;background:linear-gradient(180deg,#221756 0%,#1a1245 40%,#0f0a2a 100%)}
.top{display:flex;gap:22px;padding:150px 46px 0;align-items:stretch}
.close{font-family:SGB;font-size:46px;color:#f472b6;background:#3a2d74;border-radius:44px;padding:0 44px;display:flex;align-items:center}
.pick{flex:1;border:1px solid #3b3170;border-radius:26px;padding:18px 26px}
.pick .k{font-family:JB;font-size:28px;letter-spacing:5px;color:#a99fd0}.pick .v{font-size:42px;margin-top:4px}
.label{position:absolute;top:1120px;left:46px;font-family:JB;font-size:34px;letter-spacing:8px;color:#b8afd8}
.text{position:absolute;top:1190px;left:46px;right:46px;font-size:58px;line-height:1.5}
.text b{background:rgba(244,114,182,.18);border-radius:8px;font-weight:normal}
.bottom{position:absolute;left:46px;right:46px;bottom:120px;display:flex;align-items:center;justify-content:space-between;border-top:4px solid #2d2560;padding-top:46px}
.rec{font-family:JB;font-size:34px;letter-spacing:6px;color:#f9a8d4}.rec i{display:inline-block;width:22px;height:22px;border-radius:50%;background:#ef4444;margin-right:16px}
.stop{width:140px;height:140px;border-radius:50%;border:6px solid #f5f0ff;display:flex;align-items:center;justify-content:center}.stop span{width:52px;height:52px;border-radius:10px;background:#ef4444}`;
const html=`<html><head><style>${css}</style></head><body>
<div class="top"><div class="close">Close</div><div class="pick"><div class="k">AUDIENCE</div><div class="v">Hostile room</div></div><div class="pick"><div class="k">OPTIONS</div><div class="v">None</div></div></div>
<div class="label">MY BEST MAN SPEECH</div>
<div class="text"><b>Good evening, everyone.</b> For those who don't know me, I'm Dave's best man, and I've known him since we were seven years old. Back then he…</div>
<div class="bottom"><div class="rec"><i></i>RECORDING · YOUR OWN SPEECH</div><div class="stop"><span></span></div></div>
</body></html>`;
(async()=>{const b=await chromium.launch(),p=await b.newPage({viewport:{width:1080,height:2340}});
await p.setContent(html);await p.evaluate(()=>document.fonts.ready);await p.waitForTimeout(200);
await p.screenshot({path:here+'/room-screen-bg.png'});await b.close();})();
