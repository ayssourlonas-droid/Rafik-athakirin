import numpy as np, math, os
WORK=os.environ.get("CHAR_WORK","./work")
import matplotlib; matplotlib.use("Agg")
import matplotlib.pyplot as plt
from matplotlib.collections import PolyCollection
def rx(a): c,s=math.cos(a),math.sin(a); return np.array([[1,0,0],[0,c,-s],[0,s,c]])
def ry(a): c,s=math.cos(a),math.sin(a); return np.array([[c,0,s],[0,1,0],[-s,0,c]])
def rz(a): c,s=math.cos(a),math.sin(a); return np.array([[c,-s,0],[s,c,0],[0,0,1]])
def euler(e): return rz(e[2])@ry(e[1])@rx(e[0])
# قاعدة الوقوف: إنزال الذراعين من وضعية T (حول Z) مع ميل خفيف للخارج
BASE={"upperarm_l":(0,0,-1.38),"upperarm_r":(0,0,1.38)}
def pose_joints(rest_pos,jpar,jname,pose,hips=(0,0,0),base=BASE):
    J=len(jpar); D=[None]*J; T=[None]*J
    for j in range(J):
        e=np.eye(3)
        if jname[j] in base: e=euler(base[jname[j]])
        if jname[j] in pose: e=euler(pose[jname[j]])@e
        if jpar[j]<0:
            D[j]=e; T[j]=rest_pos[j]+np.array(hips,float)
        else:
            p=jpar[j]; D[j]=e@D[p]; T[j]=T[p]+D[p]@(rest_pos[j]-rest_pos[p])
    return np.array(D),np.array(T)
def skin(P,JI,WT,rest_pos,D,T):
    out=np.zeros((len(P),3))
    for k in range(4):
        j=JI[:,k]; v=P-rest_pos[j]
        out+=WT[:,k:k+1]*(np.einsum("nij,nj->ni",D[j],v)+T[j])
    return out
def render(Pw,F,C,yaw,ax,title="",xlim=(-0.8,0.8),ylim=(-0.05,1.95)):
    cy,sy=math.cos(yaw),math.sin(yaw)
    x=Pw[:,0]*cy+Pw[:,2]*sy; z=-Pw[:,0]*sy+Pw[:,2]*cy; y=Pw[:,1]
    tri=Pw[F]; n=np.cross(tri[:,1]-tri[:,0],tri[:,2]-tri[:,0]); ln=np.linalg.norm(n,axis=1)+1e-12; n/=ln[:,None]
    nz=-n[:,0]*sy+n[:,2]*cy
    vis=(nz>0)&(ln>1e-10)
    L=np.array([0.35,0.55,0.76]); nv=np.stack([n[:,0]*cy+n[:,2]*sy,n[:,1],nz],1)
    sh=0.45+0.55*np.clip(nv@L,0,1)
    dep=(z[F[:,0]]+z[F[:,1]]+z[F[:,2]])/3
    idx=np.where(vis)[0]; idx=idx[np.argsort(dep[idx])]
    polys=[np.stack([x[F[i]],y[F[i]]],1) for i in idx]
    col=[tuple(np.clip(C[F[i]].mean(0)*sh[i],0,1)) for i in idx]
    ax.add_collection(PolyCollection(polys,facecolors=col,edgecolors=col,linewidths=0.3))
    ax.axhline(0,color="g",lw=1); ax.set_xlim(*xlim); ax.set_ylim(*ylim); ax.set_aspect("equal"); ax.axis("off"); ax.set_title(title,fontsize=8)
def loadnpz(n):
    d=np.load(f"{WORK}/{n}.npz",allow_pickle=True)
    r={k:d[k] for k in d.files}; r["rest_pos"]=r["rest"][:,:3,3].copy(); r["jname"]=list(r["jname"]); r["jpar"]=list(r["jpar"]); return r
