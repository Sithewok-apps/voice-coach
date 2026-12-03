"""Voiceprint app icon / preview. A Python port of VoiceprintShape.swift (profile, blob, ticks)."""
import math, sys
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageChops

BG=(0x0b,0x0a,0x14); GLOW=(0x2a,0x1b,0x5c)
COOL=((0x5b,0xe7,0xff),(0x5b,0x5b,0xff)); WARM=((0xff,0x7a,0x59),(0xff,0x2e,0x93)); SUN=((0xff,0xf3,0x8a),(0xff,0x9d,0x2e))
LILAC=(0xb9,0xa8,0xff)
TOP=-math.pi/2; THIRD=2*math.pi/3
LAYERS=[(0,0.36,0.47,TOP,True,0.85,COOL),(1,0.33,0.42,TOP+THIRD,False,0.80,WARM),(2,0.28,0.30,TOP+2*THIRD,True,0.75,SUN)]

def sample(v,f):
    if not v: return 0
    return v[min(max(int(f*len(v)),0),len(v)-1)]

def profile(d,layer,progress,n=180):
    lobes=max(3,d['lobes']); off=0.5 if layer==1 else 0.0
    out=[0.0]*n; unit=[0.0]*n; sums=[0.0]*lobes; sizes=[0]*lobes
    for i in range(n):
        f=i/n
        if not f<progress: break
        unit[i]=min(max((sample(d['contour'],f)+1)/2,0),1)
        s=int(f*lobes+off)%lobes; sums[s]+=unit[i]; sizes[s]+=1
    means=[0.0]*lobes; lo=1.0; hi=0.0
    for s in range(lobes):
        if sizes[s]>0:
            means[s]=sums[s]/sizes[s]; lo=min(lo,means[s]); hi=max(hi,means[s])
    for i in range(n):
        f=i/n
        if not f<progress: break
        if layer==2: out[i]=0.5*unit[i]+0.5*sample(d['loudness'],f)
        else:
            ph=f*lobes+off; lobe=math.sqrt(0.5-0.5*math.cos(2*math.pi*ph))
            h=0.45+0.55*(means[int(ph)%lobes]-lo)/(hi-lo) if hi>lo else 0.75
            out[i]=lobe*(0.55*h+0.45*unit[i])
    if layer==2:
        formed=[out[i] for i in range(n) if i/n<progress]
        if formed:
            lo2=min(formed); hi2=max(formed)
            for i in range(n):
                if i/n<progress: out[i]=(out[i]-lo2)/(hi2-lo2) if hi2>lo2 else 0.5
    return out

def blob(c,base,amp,prof,start,cw,sub=6):
    n=len(prof); pts=[]
    for i in range(n):
        t=i/n*2*math.pi; a=start+(t if cw else -t); r=base+amp*prof[i]
        pts.append((c+math.cos(a)*r,c+math.sin(a)*r))
    mid=lambda p,q:((p[0]+q[0])/2,(p[1]+q[1])/2)
    poly=[]
    for i in range(n):
        p0=mid(pts[i-1],pts[i]); p1=pts[i]; p2=mid(pts[i],pts[(i+1)%n])
        for k in range(sub):
            t=k/sub; poly.append(((1-t)**2*p0[0]+2*t*(1-t)*p1[0]+t*t*p2[0],(1-t)**2*p0[1]+2*t*(1-t)*p1[1]+t*t*p2[1]))
    return poly

def radial(size,c,r0,r1,c0,c1):
    y,x=np.mgrid[0:size,0:size]; d=np.hypot(x-c,y-c)
    t=np.clip((d-r0)/max(r1-r0,1e-6),0,1)[...,None]
    return Image.fromarray((np.array(c0)*(1-t)+np.array(c1)*t).astype(np.uint8),'RGB')

def render(d,size=1024,radius_frac=0.5,progress=1.0,score_disc=True,center_y=0.5,ss=2):
    S=size*ss; c=S/2; R=S*radius_frac
    # background: glow
    y,x=np.mgrid[0:S,0:S]; dist=np.hypot(x-c,y-S*center_y)
    t=np.clip(dist/(S*0.62),0,1)[...,None]
    img=Image.fromarray((np.array(GLOW)*(1-t)+np.array(BG)*t).astype(np.uint8),'RGB')
    art=Image.new('RGBA',(S,S),(0,0,0,0))
    amp=0.4+0.6*d['expression']; blur=R*(0.010+0.02*(1-d['clarity']))
    for (idx,base,reach,start,cw,op,cols) in LAYERS:
        prof=profile(d,idx,progress)
        b=R*(base+(0.05*d['steadiness'] if idx==2 else 0)); a=R*reach*amp
        mask=Image.new('L',(S,S),0); ImageDraw.Draw(mask).polygon(blob(c,b,a,prof,start,cw),fill=int(255*op))
        mask=mask.filter(ImageFilter.GaussianBlur(blur))
        grad=radial(S,c,R*0.2,b+a,cols[0],cols[1])
        layer=grad.convert('RGBA'); layer.putalpha(mask)
        art=Image.alpha_composite(art,layer)
    # ticks first (under the blobs), then the canvas is screened onto the background
    canvas=Image.new('RGBA',(S,S),(0,0,0,0)); dr=ImageDraw.Draw(canvas,'RGBA')
    inner=R*0.76; lw=max(1,int(R*0.008*1.6))
    for i in range(120):
        f=i/120; a=TOP+f*2*math.pi
        formed=f<progress
        ln=R*(0.03+0.19*min(max(sample(d['loudness'],f),0),1)) if formed else R*0.03
        o=int(255*((0.5+0.4*d['fillers']) if formed else 0.22))
        dr.line([(c+math.cos(a)*inner,c+math.sin(a)*inner),(c+math.cos(a)*(inner+ln),c+math.sin(a)*(inner+ln))],fill=LILAC+(o,),width=lw)
    canvas=Image.alpha_composite(canvas,art)
    src=np.array(canvas).astype(float)/255; al=src[...,3:4]; bg=np.array(img).astype(float)/255
    scr=1-(1-bg)*(1-src[...,:3])
    img=Image.fromarray(np.clip((bg*(1-al)+scr*al)*255,0,255).astype(np.uint8),'RGB')
    dr=ImageDraw.Draw(img,'RGBA')
    if score_disc:
        r=R*0.245; dr.ellipse([c-r,c-r,c+r,c+r],fill=BG+(255,))
    return img.resize((size,size),Image.LANCZOS)

def synth(seed,lobes,expr,steady=0.7,clar=0.8,fill=0.8):
    rng=np.random.default_rng(seed)
    n=180; t=np.linspace(0,2*np.pi,n,endpoint=False)
    c=sum(rng.uniform(0.2,0.6)/(k**0.6)*np.sin(k*t+rng.uniform(0,6.28)) for k in (1,2,3,5,8,13,21,34))
    c=np.clip(c/(2*np.std(c)),-1,1)
    m=120; u=np.linspace(0,2*np.pi,m,endpoint=False)
    l=0.6+sum(rng.uniform(0.05,0.2)*np.sin(k*u+rng.uniform(0,6.28)) for k in (2,5,9,17))
    return dict(contour=list(c),loudness=list(np.clip(l,0,1)),lobes=lobes,expression=expr,steadiness=steady,clarity=clar,fillers=fill)

if __name__=='__main__':
    mode=sys.argv[1]
    if mode=='icon':
        d=synth(7,6,0.95,0.8,0.85,0.9)
        # the print fills the icon: radius a little over half so the ring nearly touches the edges
        img=render(d,1024,radius_frac=0.47,center_y=0.5)
        img.convert('RGB').save(sys.argv[2],'PNG')
    else:
        tiles=[render(synth(s,lo,ex,st,cl),420,0.48) for s,lo,ex,st,cl in [(1,4,0.2,0.9,0.9),(2,6,0.6,0.6,0.7),(3,9,1.0,0.4,0.4),(7,6,0.95,0.8,0.85)]]
        tiles.append(render(synth(2,6,0.7),420,0.48,progress=0.45))
        tiles.append(render(synth(2,6,0.7),420,0.48,progress=0.0))
        sheet=Image.new('RGB',(420*3,420*2))
        for i,tl in enumerate(tiles): sheet.paste(tl,((i%3)*420,(i//3)*420))
        sheet.save(sys.argv[2])
