import numpy as np, glob, cv2, sys
D=sys.argv[1]
fo=sorted(glob.glob(D+"/orig/f*.png")); fsm=sorted(glob.glob(D+"/in/f*.png"))
O=[cv2.imread(f) for f in fo]; SM=[cv2.imread(f) for f in fsm]
R={"leye":(60,185,0,180),"reye":(60,185,170,380),"mouth":(290,460,80,360)}
def track(frames):
    G=[cv2.cvtColor(f,cv2.COLOR_BGR2GRAY) for f in frames]; out={}
    base=np.median(np.stack(G[::3]),0).astype(np.float32)
    var=np.std(np.stack(G[::3]).astype(np.float32),0)
    for n,(r0,r1,c0,c1) in R.items():
        mask=np.zeros_like(G[0]); mask[r0:r1,c0:c1]=255; mask[var<6]=0
        p0=cv2.goodFeaturesToTrack(G[0],40,0.01,6,mask=mask)
        pos=[np.zeros(2)]; prev=G[0]; pts=p0; ref=p0.copy(); cum=np.zeros(2)
        for i in range(1,len(G)):
            nxt,st,_=cv2.calcOpticalFlowPyrLK(prev,G[i],pts,None,winSize=(21,21),maxLevel=3)
            ok=st.ravel()==1
            dlt=np.median((nxt[ok]-pts[ok]).reshape(-1,2),0) if ok.sum()>3 else np.zeros(2)
            cum=cum+dlt; pos.append(cum.copy())
            pts=nxt[ok].reshape(-1,1,2)
            if len(pts)<12:
                m2=np.zeros_like(G[i]); m2[r0:r1,c0:c1]=255; m2[var<6]=0
                pts=cv2.goodFeaturesToTrack(G[i],40,0.01,6,mask=m2)
            prev=G[i]
        out[n]=np.array(pos)
    return out
def jit(c,k=4):
    pad=np.pad(c,((k,k),(0,0)),mode="edge"); ker=np.ones(2*k+1)/(2*k+1)
    return c-np.stack([np.convolve(pad[:,i],ker,mode="same")[k:-k] for i in (0,1)],1)
c=track(O)
for n in R: print("before",n,"jitter std px",np.round(jit(c[n]).std(0),2))
H,W=O[0].shape[:2]; M={}
for n,(r0,r1,c0,c1) in R.items():
    m=np.zeros((H,W),np.float32); m[r0+8:r1-8,c0+8:c1-8]=1; M[n]=cv2.GaussianBlur(m,(0,0),9)[...,None]
def apply(F,J):
    out=[f.astype(np.float32) for f in F]
    for n in R:
        for i in range(len(F)):
            dx,dy=-J[n][i]; A=np.float32([[1,0,dx],[0,1,dy]])
            sh=cv2.warpAffine(F[i],A,(W,H),flags=cv2.INTER_CUBIC,borderMode=cv2.BORDER_REFLECT).astype(np.float32)
            out[i]=out[i]*(1-M[n])+sh*M[n]
    return [np.clip(o,0,255).astype(np.uint8) for o in out]

Js=[]; cur=O; cs=c
for it in range(2):
    J={n:np.clip(jit(cs[n],6),-12,12) for n in R}; Js.append(J); cur=apply(cur,J); cs=track(cur)
    for n in R: print("pass",it+1,n,"jitter std px",np.round(jit(cs[n]).std(0),2))
out=SM
for J in Js: out=apply(out,J)
for f,img in zip(fsm,out): cv2.imwrite(D+"/out/"+f.split("/")[-1],img)
