# Feature-based vertical ad (1080x1920). Media lives in design/room-trial (git-ignored) and the owner's Backblaze.
# Usage: python3 build_ad_features.py NEON_CLIP [DARWIN_CLIP DARWIN_AUDIO]
import subprocess, os, sys, random
from PIL import Image, ImageDraw
R="/home/user/voice-coach/design/room-trial/"; A=R+"ad/"; C="/home/user/voice-coach/design/cards/"
W="/tmp/claude-0/-home-user-voice-coach/7265b2f3-46ae-58c2-8ad4-afdccc0cdce2/scratchpad/ad2/"; os.makedirs(W,exist_ok=True)
F="/home/user/voice-coach/VoiceCoach/Fonts/"; PF=F+"PlayfairDisplay-Bold.ttf"; PFI=F+"PlayfairDisplay-BoldItalic.ttf"; JB=F+"JetBrainsMono-Bold.ttf"
NEON=sys.argv[1]; DARWIN=sys.argv[2] if len(sys.argv)>2 else None; DARWIN_AUDIO=sys.argv[3] if len(sys.argv)>3 else None
BG="0x0d0726"; FPS=30
def sh(c): subprocess.run(c,shell=True,check=True)
def dur(f): return float(subprocess.check_output(f"ffprobe -v error -show_entries format=duration -of csv=p=0 '{f}'",shell=True))
def txt(n,s): open(W+n,"w").write(s); return W+n
def cap(path,y,size=60,font=PF,start=0,end=999,color="white",box=False):
    b=":box=1:boxcolor=0x0d0726@0.72:boxborderw=24" if box else ""
    return f"drawtext=fontfile={font}:textfile={path}:fontcolor={color}:fontsize={size}:x=(w-text_w)/2:y={y}:line_spacing=12{b}:enable='between(t,{start},{end})'"
segs=[]; audio=[]  # audio: (file, start, atrim_end or None)
T=0.0
def seg(name,d,inputs,filt):
    global T
    out=W+name+".mp4"
    sh(f"ffmpeg -loglevel error -y {inputs} -filter_complex \"{filt}\" -map '[v]' -t {d:.3f} -r {FPS} -c:v libx264 -pix_fmt yuv420p -crf 18 -an {out}")
    segs.append(out); T+=d
def phone(src_inputs,d,name,extra=""):
    # scale a 1080x2340-ish app screen to full height, centred
    seg(name,d,src_inputs,f"color=c={BG}:s=1080x1920:d={d}[bg];[0:v]scale=-2:1920,setsar=1[p];[bg][p]overlay=(W-w)/2:0{extra}[v]")
# --- stars
random.seed(7); im=Image.new("RGB",(1404,2496),(13,7,38)); dr=ImageDraw.Draw(im)
for _ in range(1400):
    x,y=random.randrange(1404),random.randrange(2496); b=random.choice([90,130,180,230,255]); r=random.choice([1,1,1,2,2,3]); dr.ellipse((x-r,y-r,x+r,y+r),fill=(b,b,min(255,b+25)))
im.save(W+"stars.png")
# 1. Title
d1=dur(A+"malachi-01.mp3")+0.5; audio.append((A+"malachi-01.mp3",T+0.3))
seg("s1",d1,f"-loop 1 -i {W}stars.png",f"[0:v]zoompan=z='1+0.0009*on':d=1:x='iw/2-(iw/zoom/2)':y='ih/2-(ih/zoom/2)':s=1080x1920:fps={FPS},"+cap(txt("a1","PUBLIC SPEAKING"),820,74,JB,0.3)+","+cap(txt("a2","The final frontier."),940,92,PFI,2.6,color="0xf9a8d4")+"[v]")
# 2. Spiders over the wall of faces
d2=dur(A+"malachi-02.mp3")+0.3; audio.append((A+"malachi-02.mp3",T+0.1))
faces=["interrupter-2","nodder-3","eye-roller-4","latecomer-5","note-taker-2","phone-checker-2","nodder-6","interrupter-5","latecomer-3","eye-roller-2","note-taker-5","nodder-16"]
ins=" ".join(f"-stream_loop -1 -i {R}app-clips/{f}-idle.mp4" for f in faces)
g="".join(f"[{i}:v]scale=356:356,setsar=1[f{i}];" for i in range(12))+f"color=c={BG}:s=1080x1920:d={d2}[g-1];"
g+="".join(f"[g{i-1}][f{i}]overlay={4+(i%3)*360}:{110+(i//3)*360}[g{i}];" for i in range(12))
g+=f"[g11]"+cap(txt("b1","Most people would rather barricade\nthemselves in a closet full of spiders…"),1600,52,end=8.6)+","+cap(txt("b2","The spiders are nicer."),1640,60,PFI,8.7,color="0xf9a8d4")+"[v]"
seg("s2",d2,ins,g)
# 3+4. The Room: narrator intro, then the stumbling speaker with live reactions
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
# 5. Results
d10=dur(A+"malachi-10.mp3")+0.6; audio.append((A+"malachi-10.mp3",T+0.2))
phone(f"-loop 1 -i {C}results-low-mock.png",d10,"s5",","+cap(txt("e1","Then tells you… exactly how badly it went."),1820,44,start=0.2,box=True))
# 6. Great speeches (Darwin)
d11=dur(A+"malachi-11.mp3")+0.3; audio.append((A+"malachi-11.mp3",T+0.1))
if DARWIN:
    dd=max(dur(DARWIN),dur(DARWIN_AUDIO))+0.3 if DARWIN_AUDIO else dur(DARWIN)
    if DARWIN_AUDIO: audio.append((DARWIN_AUDIO,T+d11))
    seg("s6",d11+dd,f"-i '{DARWIN}'",f"color=c={BG}:s=1080x1920:d={d11+dd}[bg];[0:v]scale=-2:1920,setsar=1,tpad=start_mode=clone:start_duration={d11}:stop_mode=clone:stop_duration=2[p];[bg][p]overlay=(W-w)/2:0,"+cap(txt("g1","Rehearse the greatest\nspeeches in history."),1700,60,end=d11,box=True)+"[v]")
else:
    seg("s6",d11+6,f"-loop 1 -i {W}stars.png",f"[0:v]scale=1080:1920,"+cap(txt("g1","Rehearse the greatest\nspeeches in history."),760,72)+","+cap(txt("g2","[ Darwin clip goes here ]"),1100,48,JB,d11,color="0xb9a6ff")+"[v]")
# 7. Bored Hostilia
d7=dur(A+"malachi-07.mp3")+0.4; audio.append((A+"malachi-07.mp3",T+0.2))
seg("s7",d7,f"-stream_loop -1 -i {R}clips/hostilia-bored.mp4",f"color=c={BG}:s=1080x1920:d={d7}[bg];[0:v]scale=1080:1080,setsar=1[c];[bg][c]overlay=0:330,"+cap(txt("h1","Practise until even Hostilia…"),1500)+","+cap(txt("h2","…is bored."),1620,64,PFI,2.9,color="0xf9a8d4")+"[v]")
# 8+9. Butterfly + line, then the neon sign blinks on (real app recording)
d12=dur(A+"malachi-12.mp3")+0.3; audio.append((A+"malachi-12.mp3",T+0.1))
nd=dur(NEON); d89=d12+nd+0.8
seg("s89",d89,f"-i '{NEON}'",f"[0:v]scale=-2:1920,setsar=1,tpad=start_mode=clone:start_duration={d12}:stop_mode=clone:stop_duration=1[p];color=c={BG}:s=1080x1920:d={d89}[bg];[bg][p]overlay=(W-w)/2:0[v]")
TOTAL=T
open(W+"segs.txt","w").write("".join(f"file '{s}'\n" for s in segs))
sh(f"ffmpeg -loglevel error -y -f concat -safe 0 -i {W}segs.txt -c copy {W}video.mp4")
ins=""; mix=""
for i,a in enumerate(audio):
    f_,st=a[0],a[1]; tr=a[2] if len(a)>2 else None
    ins+=f"-i '{f_}' "; t=f"atrim=0:{tr}," if tr else ""
    mix+=f"[{i}:a]{t}aresample=44100,aformat=channel_layouts=stereo,adelay={int(st*1000)}|{int(st*1000)}[a{i}];"
n=len(audio)
mix+=f"aevalsrc='0.25*sin(2*PI*55*t)+0.18*sin(2*PI*82.41*t)+0.12*sin(2*PI*110*t)*(0.6+0.4*sin(2*PI*0.15*t))':s=44100:d={TOTAL},lowpass=f=400,afade=t=in:d=2,afade=t=out:st={TOTAL-3}:d=3,volume=0.2,aformat=channel_layouts=stereo[dr];"
mix+="".join(f"[a{i}]" for i in range(n))+f"[dr]amix=inputs={n+1}:normalize=0,loudnorm=I=-15:TP=-1.5[a]"
sh(f"ffmpeg -loglevel error -y {ins} -filter_complex \"{mix}\" -map '[a]' -t {TOTAL} -c:a aac -b:a 192k {W}audio.m4a")
out=C+"stage-fright-ad-features.mp4"
sh(f"ffmpeg -loglevel error -y -i {W}video.mp4 -i {W}audio.m4a -c:v copy -c:a copy -shortest -movflags +faststart {out}")
print("total",round(dur(out),1))
