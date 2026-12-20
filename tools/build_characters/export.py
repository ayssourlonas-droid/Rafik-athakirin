import json,struct,os,sys
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from build import *
def export(m,d,path):
    names=d["jname"]; jpar=[int(x) for x in d["jpar"]]; rest=d["rest_pos"]
    assert all(p<i for i,p in enumerate(jpar)), "الأب يسبق الابن"
    N=len(m.P); T=len(m.F)
    js=json.dumps({"n":N,"t":T,"j":[{"n":names[i],"p":jpar[i],"r":[round(float(v),5) for v in rest[i]]} for i in range(len(names))]},ensure_ascii=False,separators=(",",":")).encode("utf-8")
    js+=b" "*((-(8+len(js)))%4)
    out=bytearray(b"CHR1"+struct.pack("<I",len(js))+js)
    out+=m.P.astype("<f4").tobytes()
    out+=m.JI.astype(np.uint8).tobytes()
    w=np.round(m.WT*255).astype(int)
    for v in range(N):
        diff=255-w[v].sum()
        if diff: w[v][w[v].argmax()]+=diff
    out+=w.astype(np.uint8).tobytes()
    c=np.clip(np.round(m.C*255),0,255).astype(np.uint8).tobytes(); out+=c; out+=b"\0"*((-len(c))%4)
    out+=m.F.astype("<u2").tobytes()
    open(path,"wb").write(out); return len(out)
def read_back(path):
    b=open(path,"rb").read(); assert b[:4]==b"CHR1"
    jl=struct.unpack("<I",b[4:8])[0]; j=json.loads(b[8:8+jl]); o=8+jl; N,T=j["n"],j["t"]
    P=np.frombuffer(b,"<f4",N*3,o).reshape(N,3).astype(float); o+=N*12
    JI=np.frombuffer(b,np.uint8,N*4,o).reshape(N,4).astype(int); o+=N*4
    WT=np.frombuffer(b,np.uint8,N*4,o).reshape(N,4)/255; o+=N*4
    C=np.frombuffer(b,np.uint8,N*3,o).reshape(N,3)/255; o+=N*3; o+=(-(N*3))%4
    F=np.frombuffer(b,"<u2",T*3,o).reshape(T,3).astype(int); o+=T*6
    assert o==len(b),(o,len(b))
    return j,P,JI,WT,C,F
if __name__=="__main__":
    OUT=os.environ.get("CHAR_OUT","./out"); os.makedirs(OUT,exist_ok=True)
    NM={"m":"Superhero_Male_FullBody","f":"Superhero_Female_FullBody"}; AN={"m":"man","f":"woman"}
    for g in "mf":
        for o in ("wudu","prayer"):
            m,d=build(NM[g],g,o); p=f"{OUT}/{AN[g]}_{o}.bin"; sz=export(m,d,p)
            j,P,JI,WT,C,F=read_back(p)
            rp=np.array([x["r"] for x in j["j"]]); pa=[x["p"] for x in j["j"]]
            Dp,Tp=pose_joints(rp,pa,[x["n"] for x in j["j"]],{"upperarm_l":(-0.8,0,0)},(0,0,0))
            err=np.abs(skin(P,JI,WT,rp,Dp,Tp)-skin(m.P,m.JI,m.WT,d["rest_pos"],*pose_joints(d["rest_pos"],d["jpar"],d["jname"],{"upperarm_l":(-0.8,0,0)}))).max()
            print(p.split("/")[-1],f"{sz/1024:.0f} KB","verts",len(P),"tris",len(F),"maxerr",round(err,4))
