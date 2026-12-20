import json,numpy as np,math,os
from PIL import Image
from scipy.spatial import cKDTree
import fast_simplification as fs
import os
# مجلد glTF من الحزمة: Base Characters/Godot - UE (غيّره بالمتغير CHAR_PACK)
SRC=os.environ.get("CHAR_PACK","./Godot - UE/")
WORK=os.environ.get("CHAR_WORK","./work")
os.makedirs(WORK,exist_ok=True)
def acc(j,b,i):
    a=j["accessors"][i]; bv=j["bufferViews"][a["bufferView"]]
    off=bv.get("byteOffset",0)+a.get("byteOffset",0)
    ct={5126:np.float32,5125:np.uint32,5123:np.uint16,5121:np.uint8}[a["componentType"]]
    nc={"SCALAR":1,"VEC2":2,"VEC3":3,"VEC4":4,"MAT4":16}[a["type"]]
    arr=np.frombuffer(b,ct,a["count"]*nc,off).reshape(a["count"],nc)
    if a.get("normalized"): arr=arr.astype(np.float32)/np.iinfo(ct).max
    return arr
def quat(q):
    x,y,z,w=q
    return np.array([[1-2*(y*y+z*z),2*(x*y-z*w),2*(x*z+y*w)],[2*(x*y+z*w),1-2*(x*x+z*z),2*(y*z-x*w)],[2*(x*z-y*w),2*(y*z+x*w),1-2*(x*x+y*y)]])
def load(name,tex,target_tris):
    j=json.load(open(SRC+name+".gltf")); b=open(SRC+name+".bin","rb").read()
    nodes=j["nodes"]; skin=j["skins"][0]; js=skin["joints"]
    # body = the biggest mesh
    mi=max(range(len(j["meshes"])),key=lambda i:acc(j,b,j["meshes"][i]["primitives"][0]["indices"]).size)
    p=j["meshes"][mi]["primitives"][0]; at=p["attributes"]
    P=acc(j,b,at["POSITION"]).astype(np.float64); F=acc(j,b,p["indices"]).reshape(-1,3).astype(np.int64)
    UV=acc(j,b,at["TEXCOORD_0"]); JI=acc(j,b,at["JOINTS_0"]).astype(np.int64); WT=acc(j,b,at["WEIGHTS_0"]).astype(np.float64)
    # texture colors per vertex
    im=np.asarray(Image.open(SRC+tex).convert("RGB")).astype(np.float64)/255; H,W,_=im.shape
    u=np.clip(UV[:,0],0,1)*(W-1); v=np.clip(UV[:,1],0,1)*(H-1)
    C=im[np.round(v).astype(int),np.round(u).astype(int)]
    C=C**2.2*1.0  # sRGB->linear? keep sRGB look: undo
    C=C**(1/2.2)
    # dense weights
    D=np.zeros((len(P),len(js)))
    for k in range(4): np.add.at(D,(np.arange(len(P)),JI[:,k]),WT[:,k])
    # joint tree
    par={}
    for i,n in enumerate(nodes):
        for c in n.get("children",[]): par[c]=i
    jname=[nodes[k]["name"] for k in js]
    jpar=[js.index(par[k]) if par.get(k) in js else -1 for k in js]
    Wd={}
    def go(i,pM):
        n=nodes[i]; M=np.eye(4); M[:3,:3]=quat(n.get("rotation",[0,0,0,1])); M[:3,3]=n.get("translation",[0,0,0]); Wd[i]=pM@M
        for c in n.get("children",[]): go(c,Wd[i])
    go(j["scenes"][0]["nodes"][0],np.eye(4))
    rest=np.array([Wd[k] for k in js])
    # decimate
    red=1-target_tris/len(F)
    P2,F2=fs.simplify(P.astype(np.float32),F.astype(np.int32),target_reduction=red)
    P2=P2.astype(np.float64); F2=F2.astype(np.int64)
    tree=cKDTree(P); d,ix=tree.query(P2,k=3); w=1/(d+1e-6); w/=w.sum(1,keepdims=True)
    D2=(D[ix]*w[:,:,None]).sum(1); C2=(C[ix]*w[:,:,None]).sum(1)
    # keep top 4 weights
    top=np.argsort(-D2,axis=1)[:,:4]
    JI2=top.copy(); WT2=np.take_along_axis(D2,top,1); WT2/=WT2.sum(1,keepdims=True)
    return dict(P=P2,F=F2,C=C2,JI=JI2,WT=WT2,jname=jname,jpar=jpar,rest=rest,orig=len(F))
if __name__=="__main__":
    for nm,tex in (("Superhero_Male_FullBody","T_Superhero_Male_Dark.png"),("Superhero_Female_FullBody","T_Superhero_Female_Dark_BaseColor.png")):
        d=load(nm,tex,4500)
        print(nm,"verts",len(d["P"]),"tris",len(d["F"]),"from",d["orig"],"bbox",d["P"].min(0).round(2),d["P"].max(0).round(2))
        np.savez(f"{WORK}/{nm}.npz",**{k:np.array(v) for k,v in d.items() if k not in("jname",)},jname=np.array(d["jname"]))
