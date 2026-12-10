// Mock-ups: Hall of Shame cards with the take's voice print. A = corner seal, B = glow behind the villain.
// The print is a JS port of VoiceCoach/Design/PrintGeometry.swift, fed made-up take numbers.
const {cards,css,html,d64,here,chromium}=require('./cards.js');
function rng(seed){return()=>{seed=(seed*1664525+1013904223)>>>0;return seed/4294967296;}}
function smooth(v,w){const n=v.length,h=Math.max(1,w>>1);return v.map((_,i)=>{let s=0,ws=0;for(let o=-h;o<=h;o++){const k=h+1-Math.abs(o);s+=v[((i+o)%n+n)%n]*k;ws+=k;}return s/ws;});}
function scaled(v){const p=v.reduce((a,x)=>a+x*x,0)/v.length,s=1.6*Math.sqrt(p);return v.map(x=>s>1e-9?Math.max(-1,Math.min(1,x/s)):0);}
function printSVG(seed,col1,col2,size){
  const r=rng(seed),P=360,lobes=4+Math.floor(r()*4);
  let c=[],x=0;for(let i=0;i<180;i++){x=x*0.9+(r()-0.5);c.push(x);}               // fake pitch contour
  const wrapped=[...Array(P)].map((_,i)=>{const pos=i/P*c.length,lo=Math.floor(pos),hi=(lo+1)%c.length,t=pos-lo;return c[lo]*(1-t)+c[hi]*t;});
  const wide=smooth(wrapped,P/lobes),fine=smooth(wrapped,Math.max(3,P/(lobes*5)));
  const m=wide.reduce((a,b)=>a+b)/P,broad=scaled(wide.map(v=>v-m)),det=scaled(fine.map((v,i)=>v-wide[i]));
  const out=broad.map((b,i)=>Math.max(-.5,Math.min(.5,.36*b+.17*det[i])));
  const weight=.4+r()*.5,rings=12+Math.round(16*weight),hole=.12+.08*(1-weight),amp=.15+.3*r(),ripple=.004+.012*r(),band=r();
  const gaps=[...Array(2+Math.floor(r()*3))].map(()=>{const s=r();return{s,e:s+.03+r()*.05,d:.35+r()*.4};}); // pauses
  const reach=hole+.62+Math.max(...out)*amp+ripple,R=size/2/reach*.98,cx=size/2;
  let paths='';
  for(let k=0;k<rings;k++){
    const ev=k/(rings-1),f=Math.min(1,Math.max(0,ev+band*Math.sin(ev*Math.PI*5)/5));
    const col=`color-mix(in srgb, ${col1} ${Math.round(100-f*100)}%, ${col2})`;
    let d='',pen=false;
    for(let i=0;i<=P;i++){
      const ii=i%P,a=ii/P,ang=a*2*Math.PI-Math.PI/2;
      const cut=gaps.some(g=>a>=g.s&&a<=g.e&&f>g.d);
      if(cut){pen=false;continue;}
      const rad=hole+f*.62+out[ii]*amp*f*(.35+.65*f)+ripple*Math.sin(a*2*Math.PI*18+k*.9)*f;
      const px=cx+Math.cos(ang)*rad*R,py=cx+Math.sin(ang)*rad*R;
      d+=(pen?'L':'M')+px.toFixed(1)+' '+py.toFixed(1);pen=true;
    }
    paths+=`<path d="${d}" fill="none" stroke="${col}" stroke-width="${(Math.max(1.1,size*(.0075+.0085*weight)*.32)).toFixed(2)}" stroke-linecap="round"/>`;
  }
  return `<svg width="${size}" height="${size}" viewBox="0 0 ${size} ${size}" style="filter:drop-shadow(0 0 ${Math.max(2,size/120)}px ${col2})">${paths}</svg>`;
}
const tint={hostilia:['#f9a8d4','#db2777'],chihuahua:['#fde68a','#f97316'],clown:['#fca5a5','#dc2626'],critic:['#f1f5f9','#94a3b8'],coach:['#86efac','#16a34a'],grandmother:['#ddd6fe','#8b5cf6'],judge:['#fde68a','#ca8a04'],heckler:['#d9f99d','#65a30d'],knowitall:['#99f6e4','#0d9488']};
const extra=`
.whoB{position:absolute;left:0;right:0;top:640px;text-align:center;z-index:3;font-family:JB;font-size:26px;letter-spacing:6px;text-transform:uppercase}
.seal{position:absolute;right:58px;top:40px;z-index:4;width:170px;height:170px;border-radius:50%;background:radial-gradient(#1a0d3d,#0d0726);
 box-shadow:0 0 0 3px rgba(255,255,255,.08),0 10px 30px rgba(0,0,0,.5);display:flex;align-items:center;justify-content:center}
.seal-cap{position:absolute;right:58px;top:196px;width:150px;text-align:center;font-family:JB;font-size:14px;letter-spacing:3px;color:#a493d8;z-index:4}
.glow{position:absolute;left:0;right:0;top:0;height:700px;z-index:1;opacity:.9;display:flex;justify-content:center;align-items:center;padding-top:110px;overflow:hidden;-webkit-mask:linear-gradient(#000 80%,transparent)}
.glow-over{position:absolute;inset:0;z-index:1;mix-blend-mode:screen;opacity:.55;display:flex;align-items:center;justify-content:center;
 -webkit-mask:radial-gradient(closest-side,rgba(0,0,0,.25) 35%,#000 80%)}
.cardB .photo{background:transparent;box-shadow:none;z-index:2;-webkit-mask:radial-gradient(ellipse 46% 58% at 50% 42%,#000 55%,transparent 100%)}
.cardB .photo:after{display:none}.cardB .who{display:none}

`;
function htmlA(c,i){const [a,b]=tint[c.file];let h=html(c).replace('</style>',extra+'</style>');
  // move serial number left of the seal
  h=h.replace(/<span>Nº/,'<span style="margin-right:190px">Nº');
  return h.replace('<div class="photo">',`<div class="seal">${printSVG(1000+i*77,a,b,150)}</div><div class="photo">`);}
function htmlB(c,i){const [a,b]=tint[c.file];let h=html(c).replace('</style>',extra+'</style>').replace('class="card"','class="card cardB"');
  const big=printSVG(1000+i*77,a,b,860);
  h=h.replace('<div class="photo">',`<div class="glow">${big}</div><div class="photo">`);
  return h.replace('</div>\n  <div class="stamp"',`</div><div class="whoB">${c.who}</div>\n  <div class="stamp"`);}
if(require.main===module)(async()=>{
  const br=await chromium.launch(),p=await br.newPage({viewport:{width:1080,height:1350}});
  const pick=cards.filter(c=>['hostilia','chihuahua','clown'].includes(c.file));
  for(const [i,c] of pick.entries())for(const [tag,fn] of [['A',htmlA],['B',htmlB]]){
    await p.setContent(fn(c,i));await p.evaluate(()=>document.fonts.ready);await p.waitForTimeout(200);
    await p.screenshot({path:`${here}/print${tag}-${c.file}.png`});}
  await br.close();
})();
module.exports={printSVG,tint};
