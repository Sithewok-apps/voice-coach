#!/bin/bash
# usage: packroom.sh <artifact id> <output name>   -> build-out/<output name>
set -e
cd /home/user/voice-coach/build-out && rm -rf work && mkdir work
gh api repos/sithewok-apps/voice-coach/actions/artifacts/$1/zip > work/art.zip
cd work && python3 -I - "$2" <<'PY'
import zipfile, os, shutil, glob, sys
zipfile.ZipFile('art.zip').extract('StageFright-unsigned.ipa','.')
zipfile.ZipFile('StageFright-unsigned.ipa').extractall('x')
app=glob.glob('x/Payload/*.app')[0]; rc=os.path.join(app,'RoomClips'); os.makedirs(rc, exist_ok=True)
src='/home/user/voice-coach/design/room-trial/app-clips'; n=0
for f in sorted(os.listdir(src)):
    if f.endswith('.mp4'): shutil.copy(os.path.join(src,f), rc); n+=1
out='../'+sys.argv[1]
if os.path.exists(out): os.remove(out)
with zipfile.ZipFile(out,'w',zipfile.ZIP_DEFLATED) as w:
    for root,dirs,files in os.walk('x'):
        for d in dirs:
            p=os.path.join(root,d); w.write(p, os.path.relpath(p,'x')+'/')
        for f in files:
            p=os.path.join(root,f)
            zi=zipfile.ZipInfo.from_file(p, os.path.relpath(p,'x')); zi.compress_type=zipfile.ZIP_STORED if f.endswith('.mp4') else zipfile.ZIP_DEFLATED
            with open(p,'rb') as fh: w.writestr(zi, fh.read())
print('clips',n,'size',os.path.getsize(out))
PY
cd .. && rm -rf work
