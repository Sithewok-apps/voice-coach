# 30 s vertical ad (1080x1920): Malachi narration lines 1,2,7,8 + Room/villain clips + captions + synth drone.
import subprocess, random, os
from PIL import Image, ImageDraw
R="/home/user/voice-coach/design/room-trial/"; A=R+"ad/"; W=os.path.dirname(os.path.abspath(__file__))+"/"
F="/home/user/voice-coach/VoiceCoach/Fonts/"; PF=F+"PlayfairDisplay-Bold.ttf"; PFI=F+"PlayfairDisplay-BoldItalic.ttf"; JB=F+"JetBrainsMono-Bold.ttf"
BG="0x0d0726"
def sh(c): subprocess.run(c,shell=True,check=True)
def dur(f): return float(subprocess.check_output(f"ffprobe -v error -show_entries format=duration -of csv=p=0 {f}",shell=True))
# narration timeline
lines=["01","02","07","08"]; t=0.3; pos={}
for l in lines: pos[l]=t; t+=dur(A+f"malachi-{l}.mp3")+0.2
TOTAL=30.0
# starfield
random.seed(7); im=Image.new("RGB",(1404,2496),(13,7,38)); d=ImageDraw.Draw(im)
for _ in range(1400):
    x,y=random.randrange(1404),random.randrange(2496); b=random.choice([90,130,180,230,255]); r=random.choice([1,1,1,2,2,3])
    d.ellipse((x-r,y-r,x+r,y+r),fill=(b,b,min(255,b+25)))
im.save(W+"stars.png")
def txt(name,s): open(W+name,"w").write(s); return W+name
def caption(path,y,size=66,font=PF,start=0,end=99,color="white"):
    return f"drawtext=fontfile={font}:textfile={path}:fontcolor={color}:fontsize={size}:x=(w-text_w)/2:y={y}:line_spacing=14:enable='between(t,{start},{end})'"
segs=[]
def seg(name,d,vf_inputs,filt):
    out=W+name+".mp4"; sh(f"ffmpeg -loglevel error -y {vf_inputs} -filter_complex \"{filt}\" -map '[v]' -t {d:.3f} -r 30 -c:v libx264 -pix_fmt yuv420p -crf 18 -an {out}"); segs.append(out)
def square(clip,d,cap,capstart=0,cap2=None,cap2start=None):
    f=f"color=c={BG}:s=1080x1920:d={d}[bg];[0:v]scale=1080:1080,setsar=1[c];[bg][c]overlay=0:330[o];[o]{caption(txt(clip.split('/')[-1]+'.t',cap),1500,start=capstart)}"
    if cap2: f+=","+caption(txt(clip.split('/')[-1]+'.t2',cap2),1660,size=58,font=PFI,start=cap2start,color='0xf9a8d4')
    seg(os.path.basename(clip)+f"-{len(segs)}",d,f"-stream_loop -1 -i {clip}",f+"[v]")
# A: title over stars
a_end=pos["02"]
seg("A",a_end,f"-loop 1 -i {W}stars.png",
  f"[0:v]zoompan=z='1+0.0009*on':d=1:x='iw/2-(iw/zoom/2)':y='ih/2-(ih/zoom/2)':s=1080x1920:fps=30,"+
  caption(txt("a1","PUBLIC SPEAKING"),820,size=74,font=JB,start=0.3)+","+caption(txt("a2","The final frontier."),940,size=92,font=PFI,start=pos['01']+2.4,color='0xf9a8d4')+"[v]")
# B: wall of faces (3x4)
faces=["interrupter-2","nodder-3","eye-roller-4","latecomer-5","note-taker-2","phone-checker-2","nodder-6","interrupter-5","latecomer-3","eye-roller-2","note-taker-5","nodder-16"]
spider_end=pos["02"]+8.64; b=spider_end-pos["02"]
ins=" ".join(f"-stream_loop -1 -i {R}app-clips/{f}-idle.mp4" for f in faces)
grid="".join(f"[{i}:v]scale=356:356,setsar=1[f{i}];" for i in range(12))
grid+=f"color=c={BG}:s=1080x1920:d={b}[bg];[bg]"+"".join(f"[f{i}]overlay={4+(i%3)*360}:{110+(i//3)*360}[g{i}];[g{i}]" for i in range(12))
grid=grid[:-len(f'[g11];[g11]')]+"[g];[g]"+caption(txt("b1","Most people would rather barricade\nthemselves in a closet full of spiders…"),1620,size=52)+"[v]"
seg("B",b,ins,grid)
# C: Hostilia smirk – "The spiders are nicer."
c=pos["07"]-spider_end
square(R+"clips/hostilia-delight.mp4",c,"The spiders are nicer.")
# D: Bored Hostilia
dd=pos["08"]-pos["07"]
square(R+"clips/hostilia-bored.mp4",dd,"Practise until even Hostilia…",0,"…is bored.",3.0)
# E: Chihuahua / Clown / card
p8=pos["08"]
square(R+"clips/villain-17-growl.mp4",2.25,"Stage Fright.")
square(R+"clips/villain-18-honk.mp4",2.3,"Speech practice,\non your phone.")
seg("card",2.0,f"-loop 1 -i /home/user/voice-coach/design/cards/tall-chihuahua.png",
  f"color=c={BG}:s=1080x1920:d=2[bg];[0:v]scale=-1:1300[c];[bg][c]overlay=(W-w)/2:150[o];[o]"+caption(txt("e3","Nobody hears it but you."),1560,size=62)+"[v]")
# F: end card
f_d=TOTAL-sum(dur(s) for s in segs)
seg("F",f_d,f"-loop 1 -i {W}stars.png -loop 1 -i /home/user/voice-coach/design/cards/butterfly.png",
  f"[0:v]scale=1080:1920[s];[1:v]scale=220:220[b];[s][b]overlay=(W-w)/2:640[o];[o]"+caption(txt("f1","Stage Fright"),900,size=120)+","+caption(txt("f2","ON THE APP STORE"),1080,size=44,font=JB,color='0xb9a6ff')+"[v]")
open(W+"segs.txt","w").write("".join(f"file '{s}'\n" for s in segs))
sh(f"ffmpeg -loglevel error -y -f concat -safe 0 -i {W}segs.txt -c copy {W}video.mp4")
# audio: narration placed on timeline + low drone
ins=" ".join(f"-i {A}malachi-{l}.mp3" for l in lines)
mix="".join(f"[{i}:a]adelay={int(pos[l]*1000)}|{int(pos[l]*1000)},aresample=44100,pan=stereo|c0=c0|c1=c0[n{i}];" for i,l in enumerate(lines))
drone=f"aevalsrc='0.25*sin(2*PI*55*t)+0.18*sin(2*PI*82.41*t)+0.12*sin(2*PI*110*t)*(0.6+0.4*sin(2*PI*0.15*t))':s=44100:d={TOTAL},lowpass=f=400,afade=t=in:d=2,afade=t=out:st={TOTAL-2.5}:d=2.5,volume=0.22,pan=stereo|c0=c0|c1=c0[dr];"
sh(f"ffmpeg -loglevel error -y {ins} -filter_complex \"{mix}{drone}" + "".join(f"[n{i}]" for i in range(len(lines))) + f"[dr]amix=inputs={len(lines)+1}:normalize=0,loudnorm=I=-15:TP=-1.5[a]\" -map '[a]' -t {TOTAL} -c:a aac -b:a 192k {W}audio.m4a")
sh(f"ffmpeg -loglevel error -y -i {W}video.mp4 -i {W}audio.m4a -c:v copy -c:a copy -shortest -movflags +faststart /home/user/voice-coach/design/cards/stage-fright-ad-30s.mp4")
print({k:round(v,2) for k,v in pos.items()}, "total", round(dur('/home/user/voice-coach/design/cards/stage-fright-ad-30s.mp4'),2))
