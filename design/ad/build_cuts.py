# Build the short angle cuts from cuts_spec.py, reusing the v5 parts (scratchpad/ad5/*.mp4, video only).
# Usage: python3 build_cuts.py NEWCARDS_DIR NEON_SOUND [name ...]
import subprocess, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__))); from cuts_spec import CUTS
R="/home/user/voice-coach/design/room-trial/"; A=R+"ad/"; N=A+"cuts/"; C="/home/user/voice-coach/design/cards/"
V5="/tmp/claude-0/-home-user-voice-coach/7265b2f3-46ae-58c2-8ad4-afdccc0cdce2/scratchpad/clean/"  # caption-free copies of the v4/v5 parts
W="/tmp/claude-0/-home-user-voice-coach/7265b2f3-46ae-58c2-8ad4-afdccc0cdce2/scratchpad/cuts/"; os.makedirs(W,exist_ok=True)
F="/home/user/voice-coach/VoiceCoach/Fonts/"; FONTS={"PF":F+"PlayfairDisplay-Bold.ttf","PFI":F+"PlayfairDisplay-BoldItalic.ttf"}
CARDS,NEON_SOUND=sys.argv[1],sys.argv[2]; ONLY=sys.argv[3:]
BG="0x0d0726"; FPS=30; GAP=0.35; D9=6.49   # D9: where the stumble starts inside s34
def sh(c): subprocess.run(c,shell=True,check=True)
def dur(f): return float(subprocess.check_output(f"ffprobe -v error -show_entries format=duration -of csv=p=0 '{f}'",shell=True))
def capf(cap,i,name):
    if not cap: return ""
    t,y,size,font,col=cap[:5]; st=cap[5] if len(cap)>5 else 0; box=":box=1:boxcolor=0x0d0726@0.6:boxborderw=26" if len(cap)<7 else (":borderw=5:bordercolor=0x0d0726@0.55:shadowcolor=0x000000@0.75:shadowx=0:shadowy=6" if cap[6]=="shadow" else "")
    p=W+f"{name}-cap{i}.txt"; open(p,"w").write(t)
    return f",drawtext=fontfile={FONTS[font]}:textfile={p}:fontcolor={col}:fontsize={size}:x=(w-text_w)/2:y={y}:line_spacing=12{box}:alpha='if(lt(t,{st}),0,min(1,(t-{st})/0.5))'"
def shot(kind,args,d,out,cap):
    if kind=="seg":
        src,off=args; inp=f"-i {V5}{src}.mp4"; f=f"[0:v]trim=start={off},setpts=PTS-STARTPTS,tpad=stop_mode=clone:stop_duration={d}"
    elif kind=="stumble":
        off,_=args; inp=f"-i {V5}s34.mp4"; f=f"[0:v]trim=start={D9+off},setpts=PTS-STARTPTS,tpad=stop_mode=clone:stop_duration={d}"
    elif kind=="sq":
        inp=f"-stream_loop -1 -i {R}{args[0]}"; f=f"color=c={BG}:s=1080x1920:d={d}[bg];[0:v]scale=1080:1080,setsar=1[c];[bg][c]overlay=0:330"
    elif kind=="full":   # full-screen vertical crop of a square clip, slow push-in
        inp=f"-i {R}{args[0]}"; f=f"[0:v]crop=ih*9/16:ih,scale=1080:1920,setsar=1,tpad=stop_mode=clone:stop_duration={d},scale=w='1080*(1+0.12*t/{d})':h='1920*(1+0.12*t/{d})':eval=frame,crop=1080:1920"
    elif kind=="card":
        inp=f"-loop 1 -i {CARDS}/{args[0]}.png"; f=f"color=c={BG}:s=1080x1920:d={d}[bg];[0:v]scale=900:-1,zoompan=z='1+0.0006*on':d=1:x='iw/2-(iw/zoom/2)':y='ih/2-(ih/zoom/2)':s=900x1260:fps={FPS}[c];[bg][c]overlay=90:250"
    elif kind=="neon":
        inp=f"-i {V5}s9.mp4"; f=f"[0:v]trim=end={3.95 if args[0]=='short' else 99},setpts=PTS-STARTPTS,tpad=stop_mode=clone:stop_duration={d}"
    sh(f"ffmpeg -loglevel error -y {inp} -filter_complex \"{f}{capf(cap,0,os.path.basename(out))},format=yuv420p[v]\" -map '[v]' -t {d:.3f} -r {FPS} -c:v libx264 -crf 18 -an {out}")
for name,c in CUTS.items():
    if ONLY and name not in ONLY: continue
    T=0.0; segs=[]; aud=[]
    for i,beat in enumerate(c["beats"]):
        line,sh_,cap=beat[:3]; gap=beat[3] if len(beat)>3 else GAP; lead=0.02 if i>0 and len(c["beats"][i-1])>3 else 0.15
        kind,args=sh_[0],sh_[1:]
        if kind=="neon":
            parts=[N+f"{name}-{i}-{j}.mp3" for j in range(len(line.split("|||")))]
            starts=[1.6,4.1]; d=0
            for j,p in enumerate(parts): aud.append((p,T+starts[j])); d=max(d,starts[j]+dur(p))
            d=max(d+0.9, 3.95 if args[0]=="short" else 6.6)
            aud.append((NEON_SOUND,T,d))
        elif line:
            p=N+f"{name}-{i}-0.mp3"; aud.append((p,T+lead)); d=dur(p)+gap+(lead-0.15 if lead<0.15 else 0)
        else:
            off,ln=args; d=ln; aud.append((A+"stumble-1.mp3",T,ln,off))
        out=W+f"{name}-{i}.mp4"; shot(kind,args,d,out,cap); segs.append(out); T+=d
    open(W+name+".txt","w").write("".join(f"file '{s}'\n" for s in segs))
    sh(f"ffmpeg -loglevel error -y -f concat -safe 0 -i {W}{name}.txt -c copy {W}{name}-v.mp4")
    ins=""; mix=""
    for k,a in enumerate(aud):
        f_,st=a[0],a[1]; tr=""
        if len(a)==3: tr=f"atrim=0:{a[2]},afade=t=out:st={a[2]-1.2}:d=1.2,"
        if len(a)==4: tr=f"atrim=start={a[3]}:end={a[3]+a[2]},afade=t=out:st={a[3]+a[2]-0.25}:d=0.25,"
        ins+=f"-i '{f_}' "; mix+=f"[{k}:a]{tr}asetpts=PTS-STARTPTS,aresample=44100,aformat=channel_layouts=stereo,adelay={int(st*1000)}|{int(st*1000)}[a{k}];"
    n=len(aud)
    # stumble slices must end with their beat
    mix+=f"aevalsrc='0.25*sin(2*PI*55*t)+0.18*sin(2*PI*82.41*t)':s=44100:d={T},lowpass=f=400,afade=t=in:d=1.5,afade=t=out:st={T-2}:d=2,volume=0.12,aformat=channel_layouts=stereo[dr];"
    mix+="".join(f"[a{k}]" for k in range(n))+f"[dr]amix=inputs={n+1}:normalize=0,atrim=0:{T},loudnorm=I=-15:TP=-1.5[a]"
    sh(f"ffmpeg -loglevel error -y {ins} -filter_complex \"{mix}\" -map '[a]' -c:a aac -b:a 192k {W}{name}-a.m4a")
    out=C+f"stage-fright-cut-{name}.mp4"
    sh(f"ffmpeg -loglevel error -y -i {W}{name}-v.mp4 -i {W}{name}-a.m4a -c:v copy -c:a copy -shortest -movflags +faststart {out}")
    print(name,round(dur(out),1),flush=True)
