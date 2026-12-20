import numpy as np, math
from scipy.spatial import cKDTree
from sim3 import *

def vnormals(P,F):
    n=np.zeros_like(P); tri=P[F]; fn=np.cross(tri[:,1]-tri[:,0],tri[:,2]-tri[:,0])
    for k in range(3): np.add.at(n,F[:,k],fn)
    return n/(np.linalg.norm(n,axis=1,keepdims=True)+1e-12)

def group(name):
    if name=="Head": return "head"
    if name=="neck_01": return "neck"
    if name.startswith(("hand","index","middle","pinky","ring","thumb")): return "hand"
    if name.startswith("lowerarm"): return "lowerarm"
    if name.startswith("upperarm"): return "upperarm"
    if name.startswith("clavicle"): return "clavicle"
    if name.startswith(("thigh",)): return "thigh"
    if name.startswith("calf"): return "calf"
    if name.startswith(("foot","ball")): return "foot"
    return "torso"


def fill_holes(P,F,C,JI,WT,nj,max_edges=40,min_extent=0.04):
    """يسدّ الثقوب الصغيرة (فتحات التقاء الأجزاء بعد التبسيط) بمراوح مثلثات حول مركز الحلقة."""
    from collections import defaultdict
    key=np.round(P,4); _,first,inv=np.unique(key,axis=0,return_index=True,return_inverse=True)
    Fm=inv[F]; dirs=set(); 
    for f in Fm:
        for a,b in ((f[0],f[1]),(f[1],f[2]),(f[2],f[0])): dirs.add((a,b))
    bnd=[(a,b) for (a,b) in dirs if (b,a) not in dirs]
    adj=defaultdict(list)
    for a,b in bnd: adj[a].append(b); adj[b].append(a)
    seen=set(); newP=[];newF=[];newC=[];newJI=[];newWT=[]; seen_small=set()
    Dn=lambda i: np.bincount(JI[i],weights=WT[i],minlength=nj)
    for a0 in list(adj):
        if a0 in seen: continue
        comp=[];st=[a0]
        while st:
            v=st.pop()
            if v in seen: continue
            seen.add(v); comp.append(v); st+=adj[v]
        cs=set(comp); edges=[(a,b) for (a,b) in bnd if a in cs]
        if len(edges)>max_edges: continue
        pts=P[first[comp]]
        if (pts.max(0)-pts.min(0)).max()<min_extent: continue
        c=pts.mean(0); ci=len(P)+len(newP)
        dn=sum(Dn(first[v]) for v in comp)/len(comp); top=np.argsort(-dn)[:4]; w=dn[top]/dn[top].sum()
        newP.append(c); newC.append(C[first[comp]].mean(0)); newJI.append(top); newWT.append(w)
        seen_small|=cs
        for (a,b) in edges: newF.append([first[b],first[a],ci])   # عكس اتجاه الحافة
    # نافذة الخصر الأمامي: حواف حدّية متصلة داخل النافذة تُسدّ بمروحة (ثقب على شكل T بعد التبسيط)
    inwin=lambda v:(abs(P[first[v]][0])<0.09 and 0.93<P[first[v]][1]<1.12 and P[first[v]][2]>0.0)
    wedges=[(a,b) for (a,b) in bnd if inwin(a) and inwin(b) and a not in seen_small]
    if wedges:
        verts=sorted({v for e in wedges for v in e}); pts=P[first[verts]]; c=pts.mean(0); ci=len(P)+len(newP)
        dn=sum(Dn(first[v]) for v in verts)/len(verts); top=np.argsort(-dn)[:4]; w=dn[top]/dn[top].sum()
        newP.append(c); newC.append(C[first[verts]].mean(0)); newJI.append(top); newWT.append(w)
        for (a,b) in wedges: newF.append([first[b],first[a],ci])
    if not newP: return P,F,C,JI,WT
    return (np.vstack([P,newP]),np.vstack([F,np.array(newF)]),np.vstack([C,newC]),np.vstack([JI,newJI]),np.vstack([WT,newWT]))

class Mesh:
    def __init__(s,P,F,C,JI,WT): s.P=P; s.F=F; s.C=C; s.JI=JI; s.WT=WT
    def append(s,P,F,C,JI,WT):
        n=len(s.P); s.P=np.vstack([s.P,P]); s.F=np.vstack([s.F,F+n]); s.C=np.vstack([s.C,C]); s.JI=np.vstack([s.JI,JI]); s.WT=np.vstack([s.WT,WT])

def build(nm,gender,outfit):
    d=loadnpz(nm); P,F,C,JI,WT=d["P"],d["F"],d["C"].copy(),d["JI"],d["WT"]
    P,F,C,JI,WT=fill_holes(P,F,C,JI,WT,len(d["jname"]))
    d["P"],d["F"],d["C"],d["JI"],d["WT"]=P,F,C,JI,WT
    names=d["jname"]; pos={n:d["rest_pos"][i] for i,n in enumerate(names)}
    dom=JI[np.arange(len(P)),WT.argmax(1)]; vg=np.array([group(names[j]) for j in dom])
    # وجه بلا ملامح: لون جلد موحّد للرأس والرقبة (متوسط اليدين)
    skin_c=C[vg=="hand"].mean(0); C[(vg=="head")|(vg=="neck")]=skin_c
    N=vnormals(P,F)
    cen=P[F].mean(1); tg=vg[F]
    pelvis_y=pos["pelvis"][1]; neck_y=pos["neck_01"][1]; ankle_y=pos["foot_l"][1]; knee_y=pos["calf_l"][1]
    up_x=pos["upperarm_l"][0]; el_x=pos["lowerarm_l"][0]; wr_x=pos["hand_l"][0]
    head_top=P[vg=="head"][:,1].max()
    body=Mesh(P,F.copy(),C,JI,WT)
    garments=[]
    def region(mask,off,color,trim=True,ymin=None,xabs=None):
        """نسخة من مثلثات الجسم المحدّدة مدفوعة على الناظم؛ ويُقصّ الجسم تحتها عدا الحلقة الحدّية."""
        nonlocal body
        sel=np.where(mask)[0]
        if len(sel)==0: return
        vs=np.unique(F[sel]); remap=-np.ones(len(P),int); remap[vs]=np.arange(len(vs))
        gP=P[vs]+N[vs]*off; gF=remap[F[sel]]
        if ymin is not None: gP[:,1]=np.maximum(gP[:,1],ymin)      # حافة سفلية مستقيمة
        if xabs is not None: gP[:,0]=np.sign(gP[:,0])*np.minimum(np.abs(gP[:,0]),xabs)   # نهاية كمّ مستقيمة
        garments.append((gP,gF,np.tile(np.array(color,float),(len(vs),1)),JI[vs],WT[vs]))
        body.C[vs]=color   # الجسم تحت القماش بلون القماش: لا فجوات ولا تسرّب
    def loft(rings,color,nseg=22,k=6,flare=None):
        bt=cKDTree(P)
        V=[];
        for (y,cx,cz,rx,rz) in rings:
            for i in range(nseg):
                t=2*math.pi*i/nseg
                if isinstance(rx,np.ndarray): V.append([cx+rx[i]*math.cos(t),y,cz+rx[i]*math.sin(t)])
                else: V.append([cx+rx*math.cos(t),y,cz+rz*math.sin(t)])
        V=np.array(V); R=len(rings); Fl=[]
        for r in range(R-1):
            for i in range(nseg):
                a=r*nseg+i; b=r*nseg+(i+1)%nseg; c=(r+1)*nseg+i; dd=(r+1)*nseg+(i+1)%nseg
                Fl+= [[a,c,b],[b,c,dd]]
        Fl=np.array(Fl)
        # توجيه الأوجه نحو الخارج
        ctr=np.array([[ (rings[i//nseg][1]),V[i][1],(rings[i//nseg][2]) ] for i in range(len(V))])
        tri=V[Fl]; n=np.cross(tri[:,1]-tri[:,0],tri[:,2]-tri[:,0]); out=tri.mean(1)-ctr[Fl].mean(1); out[:,1]=0
        flip=(n*out).sum(1)<0; Fl[flip]=Fl[flip][:,[0,2,1]]
        # أوزان من أقرب رؤوس الجسم
        dd,ix=bt.query(V,k=k); w=1/(dd+1e-4); w/=w.sum(1,keepdims=True)
        Dn=np.zeros((len(V),len(names)))
        for kk in range(k):
            for q in range(4): np.add.at(Dn,(np.arange(len(V)),JI[ix[:,kk],q]),w[:,kk]*WT[ix[:,kk],q])
        top=np.argsort(-Dn,1)[:,:4]; JIv=top; WTv=np.take_along_axis(Dn,top,1); WTv/=WTv.sum(1,keepdims=True)
        garments.append((V,Fl,np.tile(np.array(color,float),(len(V),1)),JIv,WTv))
    def skirt_rings(y0,y1,n,m0,m1,nseg=22):
        """حلقات تلتفّ حول الجسم بنصف قطر فعلي لكل زاوية (أكبر مسافة لرؤوس الجسم) + هامش؛ فلا يخترق الجسم القماش."""
        rs=[]; ang=2*math.pi*np.arange(nseg)/nseg
        for k in range(n):
            y=y0+(y1-y0)*k/(n-1); m=m0+(m1-m0)*k/(n-1)
            sel=P[(np.abs(P[:,1]-y)<0.035)&np.isin(vg,['torso','thigh','calf','foot'])]; sel=sel[np.abs(sel[:,0])<0.4]
            cz=(sel[:,2].min()+sel[:,2].max())/2
            dx=sel[:,0]; dz=sel[:,2]-cz; rr=np.hypot(dx,dz); aa=np.arctan2(dz,dx)%(2*math.pi)
            r=np.zeros(nseg)
            for i in range(nseg):
                da=np.abs((aa-ang[i]+math.pi)%(2*math.pi)-math.pi); w=da<math.pi/nseg*2.2
                r[i]=rr[w].max() if w.any() else 0
            for _ in range(2):   # سدّ الفراغات ثم تنعيم دائري
                for i in range(nseg):
                    if r[i]==0: r[i]=max(r[i-1],r[(i+1)%nseg])
            r=(np.roll(r,1)+2*r+np.roll(r,-1))/4+m
            rs.append((y,0.0,cz,r,None))
        return rs
    WHITE=(0.93,0.93,0.91)
    if gender=="m" and outfit=="wudu":
        sleeve=up_x+0.55*(el_x-up_x)
        shirt=(cen[:,1]>=pelvis_y-0.10)&(cen[:,1]<=neck_y+0.03)&(np.abs(cen[:,0])<=sleeve)&~np.isin(tg,["head","neck","hand","lowerarm"]).any(1)
        region(shirt,0.016,(0.62,0.74,0.82),ymin=pelvis_y-0.10,xabs=sleeve)
        y_low=ankle_y+0.45*(knee_y-ankle_y)
        trou=(cen[:,1]>=y_low)&(cen[:,1]<pelvis_y+0.08)&(np.abs(cen[:,0])<0.4)&~(tg=="foot").any(1)
        region(trou,0.012,(0.36,0.40,0.50),ymin=y_low)
    elif gender=="m" and outfit=="prayer":
        up=(cen[:,1]>=pelvis_y-0.10)&(cen[:,1]<=neck_y+0.03)&(np.abs(cen[:,0])<=wr_x-0.04)&~np.isin(tg,["head","neck","hand"]).any(1)
        region(up,0.02,WHITE,ymin=pelvis_y-0.10,xabs=wr_x-0.04)
        loft(skirt_rings(pelvis_y,ankle_y+0.08,10,0.03,0.07),WHITE)
        cap=(cen[:,1]>head_top-0.07)&(tg=="head").all(1)
        region(cap,0.014,WHITE,trim=False,ymin=head_top-0.07)
    elif gender=="f":
        sleeve=(up_x+0.55*(el_x-up_x)) if outfit=="wudu" else wr_x-0.04
        col=(0.86,0.78,0.80) if outfit=="wudu" else (0.30,0.33,0.42)
        up=(cen[:,1]>=pelvis_y-0.10)&(cen[:,1]<=neck_y+0.03)&(np.abs(cen[:,0])<=sleeve)&~np.isin(tg,["head","neck","hand"]).any(1)
        if outfit=="wudu": up&=~(tg=="lowerarm").any(1)
        region(up,0.02,col,ymin=pelvis_y-0.10,xabs=sleeve)
        loft(skirt_rings(pelvis_y,ankle_y+0.07,10,0.03,0.09),col)
        # الخمار: الرأس عدا نافذة الوجه + كساء على الكتفين
        H=P[vg=="head"]; zc=np.median(H[:,2]); ymin=H[:,1].min()
        face=(np.abs(cen[:,0])<0.072)&(cen[:,2]>zc+0.018)&(cen[:,1]>ymin+0.01)&(cen[:,1]<head_top-0.075)
        veil=(tg=="head").all(1)&~face
        vcol=(0.95,0.95,0.95) if outfit=="wudu" else (0.20,0.22,0.30)
        region(veil,0.018,vcol,trim=False)
        yend=1.40 if outfit=="wudu" else 1.12
        ymax=ymin+0.005
        rings=[]
        n=9
        for k in range(n):
            t=k/(n-1); e=0.5-0.5*math.cos(math.pi*min(1,t*1.15))   # نمو ناعم للنصف القطر
            y=ymax-(ymax-yend)*t
            rings.append((y,0.0,zc-0.01+0.0*t,0.092+(0.25-0.092)*e,0.10+(0.16-0.10)*e))
        loft(rings,vcol)
    for g in garments: body.append(*g)
    return body,d

if __name__=="__main__":
    import matplotlib.image as mi
    NM={"m":"Superhero_Male_FullBody","f":"Superhero_Female_FullBody"}
    fig,axs=plt.subplots(2,6,figsize=(16,7.2))
    for r,(g,o) in enumerate((("m","wudu"),("m","prayer"),("f","wudu"),("f","prayer"))):
        if r>=2: pass
    plot=0
    fig,axs=plt.subplots(1,8,figsize=(20,5.2))
    for (g,o) in (("m","wudu"),("m","prayer"),("f","wudu"),("f","prayer")):
        m,d=build(NM[g],g,o); D,T=pose_joints(d["rest_pos"],d["jpar"],d["jname"],{})
        Pw=skin(m.P,m.JI,m.WT,d["rest_pos"],D,T)
        print(g,o,"verts",len(m.P),"tris",len(m.F))
        render(Pw,m.F,m.C,0.0,axs[plot],f"{g} {o} front"); render(Pw,m.F,m.C,math.pi/2,axs[plot+1],"side"); plot+=2
    fig.tight_layout(); fig.savefig("sheet_outfits.png",dpi=60)
