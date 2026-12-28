# Stage Fright ad v3 (1080x1920, ~65 s). Script: design/ad/script.md. Media in design/room-trial (git-ignored) + owner's Backblaze.
# Usage: python3 build_ad_v3.py NEON_CLIP DARWIN_CLIP DARWIN_AUDIO
import subprocess, os, sys, random, math, wave, struct
from PIL import Image, ImageDraw, ImageFilter, ImageFont
R="/home/user/voice-coach/design/room-trial/"; A=R+"ad/"; C="/home/user/voice-coach/design/cards/"
W="/tmp/claude-0/-home-user-voice-coach/7265b2f3-46ae-58c2-8ad4-afdccc0cdce2/scratchpad/ad3/"; os.makedirs(W,exist_ok=True)
F="/home/user/voice-coach/VoiceCoach/Fonts/"; PF=F+"PlayfairDisplay-Bold.ttf"; PFI=F+"PlayfairDisplay-BoldItalic.ttf"; JB=F+"JetBrainsMono-Bold.ttf"
NEON,DARWIN,DARWIN_AUDIO=sys.argv[1:4]
BG="0x0d0726"; FPS=30; SR=44100
def sh(c): subprocess.run(c,shell=True,check=True)
def dur(f): return float(subprocess.check_output(f"ffprobe -v error -show_entries format=duration -of csv=p=0 '{f}'",shell=True))
def txt(n,s): open(W+n,"w").write(s); return W+n
def cap(path,y,size=60,font=PF,start=0,end=999,color="white",box=False,fade=0):
    b=":box=1:boxcolor=0x0d0726@0.72:boxborderw=24" if box else ""
    a=f":alpha='if(lt(t,{start}),0,min(1,(t-{start})/{fade}))'" if fade else ""
    return f"drawtext=fontfile={font}:textfile={path}:fontcolor={color}:fontsize={size}:x=(w-text_w)/2:y={y}:line_spacing=12{b}{a}:enable='between(t,{start},{end})'"
segs=[]; audio=[]; T=0.0
def seg(name,d,inputs,filt):
    global T
    out=W+name+".mp4"
    sh(f"ffmpeg -loglevel error -y {inputs} -filter_complex \"{filt}\" -map '[v]' -t {d:.3f} -r {FPS} -c:v libx264 -pix_fmt yuv420p -crf 18 -an {out}")
    segs.append(out); T+=d
def frames_seg(name,d,draw,caps=""):
    fd=W+name+"_f/"; os.makedirs(fd,exist_ok=True)
    for i in range(int(round(d*FPS))): draw(i/FPS).save(fd+f"{i:05d}.png")
    seg(name,d,f"-framerate {FPS} -i {fd}%05d.png",f"[0:v]format=yuv420p{(','+caps) if caps else ''}[v]")
def ease(x): x=max(0,min(1,x)); return x*x*(3-2*x)
# ---------- stars
random.seed(7); im=Image.new("RGB",(1404,2496),(13,7,38)); dr=ImageDraw.Draw(im)
for _ in range(1600):
    x,y=random.randrange(1404),random.randrange(2496); b=random.choice([90,130,180,230,255]); r=random.choice([1,1,1,2,2,3]); dr.ellipse((x-r,y-r,x+r,y+r),fill=(b,b,min(255,b+25)))
im.save(W+"stars.png")
# 1. Title — faster star drift
d1=dur(A+"malachi-01b.mp3")+0.6; audio.append((A+"malachi-01b.mp3",T+0.3))
seg("s1",d1,f"-loop 1 -i {W}stars.png",f"[0:v]zoompan=z='1+0.0035*on':d=1:x='iw/2-(iw/zoom/2)':y='ih/2-(ih/zoom/2)':s=1080x1920:fps={FPS},"+cap(txt("a1","PUBLIC SPEAKING"),800,74,JB,0.3)+","+cap(txt("a2","The REAL final frontier."),930,86,PFI,2.6,color="0xf9a8d4")+"[v]")
# 2. Spiders
d2=dur(A+"malachi-02b.mp3")+0.3; audio.append((A+"malachi-02b.mp3",T+0.1))
faces=["interrupter-2","nodder-3","eye-roller-4","latecomer-5","note-taker-2","phone-checker-2","nodder-6","interrupter-5","latecomer-3","eye-roller-2","note-taker-5","nodder-16"]
ins=" ".join(f"-stream_loop -1 -i {R}app-clips/{f}-idle.mp4" for f in faces)
g="".join(f"[{i}:v]scale=356:356,setsar=1[f{i}];" for i in range(12))+f"color=c={BG}:s=1080x1920:d={d2}[g-1];"
g+="".join(f"[g{i-1}][f{i}]overlay={4+(i%3)*360}:{110+(i//3)*360}[g{i}];" for i in range(12))
g+=f"[g11]"+cap(txt("b1","Most people would rather sit\nin a closet full of spiders…"),1600,54,end=7.2)+","+cap(txt("b2","The spiders are nicer."),1640,60,PFI,8.5,color="0xf9a8d4")+"[v]"
seg("s2",d2,ins,g)
# 3+4. The Room
d9=dur(A+"malachi-09.mp3")+0.3; STUMBLE=13.4
audio.append((A+"malachi-09.mp3",T+0.1)); audio.append((A+"stumble-1.mp3",T+d9,STUMBLE))
d34=d9+STUMBLE+0.4
tiles=[("interrupter-2",None,0),("hostilia","hostilia-delight",8.8),("nodder-3",None,0),("villain-17","villain-17-growl",0.9),
       ("villain-18","villain-18-honk",6.0),("snacker-1","snacker-1-displeased",4.0),("villain-20","villain-20-eyebrow",9.6),("latecomer-3",None,0),
       ("yawner-1","yawner-1-bored",7.0),("villain-13","villain-13-laugh",11.0),("phone-checker-2","phone-checker-2-bored",10.0),("eye-roller-2","eye-roller-2-bored",4.8)]
ins=f"-loop 1 -i {C}room-screen-bg.png "; k=1; f=f"[0:v]scale=1080:2340,trim=duration={d34}[s0];"; last="s0"
for i,(who,react,at) in enumerate(tiles):
    x=46+(i%4)*251; y=300+(i//4)*251
    ins+=f"-stream_loop -1 -i {R}app-clips/{who}-idle.mp4 "; f+=f"[{k}:v]scale=235:235,setsar=1[i{i}];[{last}][i{i}]overlay={x}:{y}:shortest=0[t{i}];"; last=f"t{i}"; k+=1
    if react:
        st=d9+at; ins+=f"-i {R}app-clips/{react}.mp4 "; f+=f"[{k}:v]scale=235:235,setsar=1,setpts=PTS+{st}/TB[r{i}];[{last}][r{i}]overlay={x}:{y}:eof_action=pass:enable='between(t,{st},{st+5})'[u{i}];"; last=f"u{i}"; k+=1
f+=f"[{last}]scale=-2:1920,setsar=1[p];color=c={BG}:s=1080x1920:d={d34}[bg];[bg][p]overlay=(W-w)/2:0,"+cap(txt("c1","Stage Fright puts you in front of a room…\nthat wants you to fail."),1250,50,end=d9,box=True)+"[v]"
seg("s34",d34,ins,f)
# 5+6. Results: zoomed (no Close), red teacher's circle, then glide to the voice print
d10=dur(A+"malachi-10.mp3")+0.4; d14=dur(A+"malachi-14.mp3")+0.6
audio.append((A+"malachi-10.mp3",T+0.2)); audio.append((A+"malachi-14.mp3",T+d10))
base=Image.open(C+"results-low-mock.png").convert("RGB")
cx,cy,rx,ry=203,384,195,128; pts=[]
for j in range(260):
    a=-0.5+j/259*(2*math.pi*1.12); grow=1+0.06*(a/(2*math.pi))
    rr=1+0.035*math.sin(3*a+0.7)
    pts.append((cx+rx*grow*rr*math.cos(a), cy+ry*grow*rr*math.sin(a)+6*math.sin(a*0.5)))
def win(t):
    zA=(1080,1920,0,255); zB=(900,1600,90,330)
    e=ease((t-d10)/1.3)
    return tuple(zA[i]+(zB[i]-zA[i])*e for i in range(4))
def draw56(t):
    im=base.copy(); p=ease((t-1.7)/0.7)
    n=int(p*len(pts))
    if n>1:
        d=ImageDraw.Draw(im); d.line(pts[:n],fill=(225,29,42),width=12,joint="curve")
    w,h,x,y=win(t); return im.crop((int(x),int(y),int(x+w),int(y+h))).resize((1080,1920),Image.LANCZOS)
frames_seg("s56",d10+d14,draw56,cap(txt("e1","Then tells you… exactly how badly it went."),1820,44,start=0.2,end=d10,box=True)+","+cap(txt("e2","Every take draws a one-of-a-kind voice print.\nLike a fingerprint… of your panic."),1740,44,start=d10,box=True))
# 7. Darwin
d11=dur(A+"malachi-11b.mp3")+0.3; audio.append((A+"malachi-11b.mp3",T+0.1))
dd=max(dur(DARWIN),dur(DARWIN_AUDIO))+0.3; audio.append((DARWIN_AUDIO,T+d11))
seg("s7",d11+dd,f"-i '{DARWIN}'",f"color=c={BG}:s=1080x1920:d={d11+dd}[bg];[0:v]scale=-2:1920,setsar=1,tpad=start_mode=clone:start_duration={d11}:stop_mode=clone:stop_duration=2[p];[bg][p]overlay=(W-w)/2:0,"+cap(txt("g1","Rehearse some of the greatest\nspeeches in history."),1700,56,end=d11,box=True)+"[v]")
# 8. Cards: Hostilia, then the Clown, both share away, the Clown framed
d13=dur(A+"malachi-13.mp3")+1.0; O=0.2; audio.append((A+"malachi-13.mp3",T+O))
tC,tS,tF=O+3.95,O+5.9,O+7.95
hos=Image.open(C+"tall-hostilia.png").convert("RGBA"); clo=Image.open(C+"tall-clown.png").convert("RGBA")
bgc=Image.new("RGB",(1080,1920),(13,7,38)); spot=Image.new("L",(1080,1920),0); ImageDraw.Draw(spot).ellipse((-200,200,1280,1500),fill=120); spot=spot.filter(ImageFilter.GaussianBlur(160))
bgc=Image.composite(Image.new("RGB",(1080,1920),(52,30,110)),bgc,spot)
# ornate frame
FW,FH=860,1150; frame=Image.new("RGBA",(FW,FH),(0,0,0,0)); fd=ImageDraw.Draw(frame)
for k2,(col) in enumerate([(120,84,20),(212,166,62),(246,214,120),(170,124,36),(232,190,90),(140,98,24)]):
    m=k2*16; fd.rounded_rectangle((m,m,FW-m,FH-m),radius=18,fill=col+(255,))
fd.rectangle((100,100,FW-100,FH-100),fill=(0,0,0,0))
for cxx,cyy in [(48,48),(FW-48,48),(48,FH-48),(FW-48,FH-48)]: fd.ellipse((cxx-30,cyy-30,cxx+30,cyy+30),fill=(250,222,140,255),outline=(140,98,24,255),width=6)
plaque_font=ImageFont.truetype(PFI,34)
def card(img,w): return img.resize((w,int(w*img.height/img.width)),Image.LANCZOS)
def put(im,c,cxp,cyp,alpha=1.0,rot=0):
    if rot: c=c.rotate(rot,expand=True,resample=Image.BICUBIC)
    if alpha<1: a=c.split()[3].point(lambda v:int(v*alpha)); c=c.copy(); c.putalpha(a)
    im.paste(c,(int(cxp-c.width/2),int(cyp-c.height/2)),c)
def draw8(t):
    im=bgc.copy()
    if t<tF-0.3:
        sp=ease((t-tS)/0.55); fly=-1500*sp
        e=ease((t-tC)/0.45)
        hw=int(760+(480-760)*e); hx=540+(290-540)*e
        a=ease((t-O)/0.35)
        if a>0: put(im,card(hos,max(10,int(hw*(0.9+0.1*a)))),hx,880+fly,a,rot=6*sp)
        if t>=tC: put(im,card(clo,480),1350+(790-1350)*e,880+fly,1.0,rot=-6*sp)
    else:
        fa=ease((t-(tF-0.3))/0.3); drop=ease((t-tF)/0.5)
        fr=frame.copy(); a=fr.split()[3].point(lambda v:int(v*fa)); fr.putalpha(a); im.paste(fr,(110,300),fr)
        cy2=-700+(875+700)*drop+ (18*math.sin(min(1,(t-tF-0.5)/0.25)*math.pi) if t>tF+0.5 else 0)
        put(im,card(clo,640),540,cy2)
        if drop>=1:
            d=ImageDraw.Draw(im); d.rounded_rectangle((330,1490,750,1560),radius=8,fill=(214,170,70)); d.text((540,1525),"“Two Honks”, 2026",font=plaque_font,fill=(40,24,8),anchor="mm")
    return im
capc=cap(txt("h1","Wear your fails like a badge of honor."),1720,54,start=O,end=tC-0.05)+","+cap(txt("h2","Collect them."),1720,62,start=tC,end=tS-0.05)+","+cap(txt("h3","Share them."),1720,62,start=tS,end=tF-0.05)+","+cap(txt("h4","Frame them."),1690,84,PFI,start=tF,color="0xf9a8d4")
frames_seg("s8",d13,draw8,capc)
# 9. Logo: only the neon sign blinks on (with hum and fizzle), then the line fades in
sh(f"ffmpeg -loglevel error -y -i '{NEON}' -vf fps=60 -an -c:v libx264 -crf 16 -pix_fmt yuv420p {W}neon60.mp4")
lum=subprocess.check_output(f"ffmpeg -loglevel error -i {W}neon60.mp4 -vf \"crop=1206:180:0:1150,scale=120:18,format=gray,signalstats,metadata=print:key=lavfi.signalstats.YAVG:file=-\" -f null - | grep -o 'YAVG=[0-9.]*'",shell=True).decode().split()
on=[float(x.split('=')[1])>50 for x in lum]
lit=next(i for i in range(len(on)) if all(on[i:i+30]))/60
d12=dur(A+"malachi-12.mp3"); tT=lit+0.9; d9s=tT+d12+1.6
audio.append((A+"malachi-12.mp3",T+tT+0.1))
lf=f"[0:v]crop=1206:300:0:1050,scale=1080:-2,setsar=1,trim=duration={lit+0.5},setpts=PTS-STARTPTS,tpad=stop_mode=clone:stop_duration={d9s},format=yuva444p,geq=lum='p(X,Y)':cb='p(X,Y)':cr='p(X,Y)':a='255*min(1,min(Y,H-Y)/90)*min(1,min(X,W-X)/40)'[s];color=c=0x150c34:s=1080x1920:d={d9s}[bg];[bg][s]overlay=0:700,"
lf+=cap(txt("i1","Turn butterflies"),1080,96,PF,start=tT,fade=0.8)+","+cap(txt("i2","into confidence."),1210,96,PFI,start=tT,color="0xc4a1ff",fade=0.8)+"[v]"
seg("s9",d9s,f"-i {W}neon60.mp4",lf)
# neon sound: hum while lit, crackle on each switch-on
n=int(d9s*SR); buf=[0.0]*n; random.seed(3); prev=False
for fi,state in enumerate(on):
    if state and not prev:
        s0=int(fi/60*SR)
        for j in range(int(0.07*SR)):
            if s0+j<n: buf[s0+j]+=random.uniform(-1,1)*0.45*math.exp(-j/(0.018*SR))
    prev=state
lp=0.0
for i in range(n):
    t=i/SR; fi=min(len(on)-1,int(t*60)); state=on[fi] if t<len(on)/60 else True
    if state:
        h=0.22*math.sin(2*math.pi*120*t)+0.12*math.sin(2*math.pi*240*t)+0.06*math.sin(2*math.pi*360*t)+0.03*random.uniform(-1,1)
        fade=1.0 if t<d9s-1.5 else max(0,(d9s-t)/1.5)
        level=0.55 if t<lit+0.6 else 0.28
        buf[i]+=h*level*fade
with wave.open(W+"neon.wav","wb") as wv:
    wv.setnchannels(1); wv.setsampwidth(2); wv.setframerate(SR)
    wv.writeframes(b"".join(struct.pack("<h",int(max(-1,min(1,v))*30000)) for v in buf))
audio.append((W+"neon.wav",T-d9s))
# ---------- space ambience for the opening (original, synthesised)
AMB=17.0; m=int(AMB*SR); random.seed(11); amb=[]; b1=b2=0.0; ph=0.0
for i in range(m):
    t=i/SR; w=random.uniform(-1,1); b1=0.995*b1+0.005*w; b2=0.9*b2+0.1*w
    wind=(b1*6+ (b2-b1)*0.35)*(0.7+0.3*math.sin(2*math.pi*0.11*t))
    rumble=0.35*math.sin(2*math.pi*38*t)+0.25*math.sin(2*math.pi*41.5*t)
    fr=700+22*t; ph+=2*math.pi*fr/SR; whine=0.06*min(1,t/8)*math.sin(ph)*(0.6+0.4*math.sin(2*math.pi*0.3*t))
    env=min(1,t/2.5)*(1 if t<11 else max(0,(AMB-t)/(AMB-11)))
    amb.append((wind*0.5+rumble*0.5+whine)*env)
with wave.open(W+"space.wav","wb") as wv:
    wv.setnchannels(1); wv.setsampwidth(2); wv.setframerate(SR)
    wv.writeframes(b"".join(struct.pack("<h",int(max(-1,min(1,v*0.8))*30000)) for v in amb))
audio.append((W+"space.wav",0.0))
TOTAL=T
open(W+"segs.txt","w").write("".join(f"file '{s}'\n" for s in segs))
sh(f"ffmpeg -loglevel error -y -f concat -safe 0 -i {W}segs.txt -c copy {W}video.mp4")
ins=""; mix=""
for i,a in enumerate(audio):
    f_,st=a[0],a[1]; tr=a[2] if len(a)>2 else None
    ins+=f"-i '{f_}' "; t=f"atrim=0:{tr}," if tr else ""
    mix+=f"[{i}:a]{t}aresample=44100,aformat=channel_layouts=stereo,adelay={int(st*1000)}|{int(st*1000)}[a{i}];"
nA=len(audio)
mix+=f"aevalsrc='0.25*sin(2*PI*55*t)+0.18*sin(2*PI*82.41*t)+0.12*sin(2*PI*110*t)*(0.6+0.4*sin(2*PI*0.15*t))':s=44100:d={TOTAL},lowpass=f=400,volume='if(lt(t,14),0,min(1,(t-14)/3))':eval=frame,afade=t=out:st={TOTAL-d9s}:d=2,volume=0.18,aformat=channel_layouts=stereo[dr];"
mix+="".join(f"[a{i}]" for i in range(nA))+f"[dr]amix=inputs={nA+1}:normalize=0,loudnorm=I=-15:TP=-1.5[a]"
sh(f"ffmpeg -loglevel error -y {ins} -filter_complex \"{mix}\" -map '[a]' -t {TOTAL} -c:a aac -b:a 192k {W}audio.m4a")
out=C+"stage-fright-ad-v3.mp4"
sh(f"ffmpeg -loglevel error -y -i {W}video.mp4 -i {W}audio.m4a -c:v copy -c:a copy -shortest -movflags +faststart {out}")
print("total",round(dur(out),1),"lit at",round(lit,2))
