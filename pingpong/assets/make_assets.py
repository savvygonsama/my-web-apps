import numpy as np, math, os, sys
from PIL import Image, ImageFilter
OUT=sys.argv[1]
rs=np.random.default_rng(7)
def octave(n, cells, seed):
    g=np.random.default_rng(seed).random((cells+1,cells+1)).astype(np.float32)
    im=Image.fromarray((g*255).astype(np.uint8)).resize((n,n),Image.BICUBIC)
    return np.asarray(im,np.float32)/255
def fbm(n, base, octs, seed, gain=0.5):
    s=np.zeros((n,n),np.float32); a=1; t=0
    for i in range(octs):
        s+=a*octave(n, base*2**i, seed+i); t+=a; a*=gain
    return s/t
def sample(img, x, y):
    n=img.shape[0]; x=np.clip(x,0,n-1.001); y=np.clip(y,0,n-1.001)
    x0=np.floor(x).astype(int); y0=np.floor(y).astype(int); fx=x-x0; fy=y-y0
    x1=np.minimum(x0+1,n-1); y1=np.minimum(y0+1,n-1)
    return (img[y0,x0]*(1-fx)*(1-fy)+img[y0,x1]*fx*(1-fy)+img[y1,x0]*(1-fx)*fy+img[y1,x1]*fx*fy)
N=1024
yy,xx=np.mgrid[0:N,0:N].astype(np.float32)
# ---- wood: light grey, grain runs vertically (along the handle)
warp=fbm(N,3,5,11)
warp2=fbm(N,6,4,21)
u=xx/N*70 + (warp-0.5)*3.0 + (warp2-0.5)*0.6 + yy/N*1.5
ring=np.abs(np.sin(u*math.pi))**0.18
fib=fbm(N,4,2,31)
fibers=np.asarray(Image.fromarray((octave(N,1,0)*0+rs.random((N,N))*255).astype(np.uint8)).resize((N,N)).filter(ImageFilter.GaussianBlur(0)),np.float32)/255
# stretch fibers along y
fstr=np.asarray(Image.fromarray((rs.random((N//16,N))*255).astype(np.uint8)).resize((N,N),Image.BICUBIC),np.float32)/255
band=fbm(N,3,3,51); band=np.asarray(Image.fromarray((band*255).astype(np.uint8)).resize((N//8,N)).resize((N,N),Image.BICUBIC),np.float32)/255
v=0.97-0.2*(1-ring)-0.08*(fstr-0.5)-0.16*(band-0.5)
v=np.clip(v,0,1)
warm=np.stack([v, v*0.985, v*0.955],-1)
Image.fromarray((warm*255).astype(np.uint8)).save(f"{OUT}/wood.png")
# ---- rubber top sheet: near white, fine grain + soft sheen
n2=512
yy2,xx2=np.mgrid[0:n2,0:n2].astype(np.float32)
fine=np.random.default_rng(5).random((n2,n2)).astype(np.float32)
fine=np.asarray(Image.fromarray((fine*255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(0.7)),np.float32)/255
sheen=np.exp(-(((xx2-n2*0.35)/(n2*0.35))**2+((yy2-n2*0.3)/(n2*0.25))**2))
rv=np.clip(0.86+0.06*(fine-0.5)+0.12*sheen,0,1)
Image.fromarray((np.stack([rv,rv,rv],-1)*255).astype(np.uint8)).save(f"{OUT}/rubber.png")
# ---- pack art: fluid marble (domain warped), 3 palettes
def marble(pal, seed):
    q1=fbm(N,2,5,seed); q2=fbm(N,2,5,seed+50)
    w1=fbm(N,2,5,seed+100); w2=fbm(N,2,5,seed+150)
    X=N*0.15+xx*0.7+(q1-0.5)*N*0.3; Y=N*0.15+yy*0.7+(q2-0.5)*N*0.3
    r=sample(w1,X,Y); r2=sample(w2,X*1.3,Y*1.3)
    t=np.clip((r-0.3)/0.4,0,1)
    t=(np.sin(t*math.pi*3+r2*4)*0.5+0.5)
    stops=np.array(pal,np.float32)/255
    k=len(stops)-1
    idx=np.clip(t*k,0,k-1e-4); i0=idx.astype(int); f=(idx-i0)[...,None]
    col=stops[i0]*(1-f)+stops[i0+1]*f
    # bright veins
    vein=np.exp(-((np.sin(r*math.pi*9))**2)/0.003)
    col=col+vein[...,None]*0.55
    # vignette darker edges
    d=np.sqrt(((xx-N/2)/N)**2+((yy-N/2)/N)**2)
    col=col*(1-0.55*np.clip(d*1.4-0.15,0,1))[...,None]
    return Image.fromarray((np.clip(col,0,1)*255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(0.6))
marble([(8,10,40),(40,30,120),(20,110,220),(120,220,255),(250,250,255),(150,60,200),(12,8,40)],200).save(f"{OUT}/pack_blue.png")
marble([(30,4,8),(140,10,30),(230,60,30),(255,170,60),(255,240,200),(190,20,60),(40,4,10)],300).save(f"{OUT}/pack_red.png")
marble([(4,24,24),(10,90,80),(30,190,150),(170,255,210),(240,255,245),(40,120,160),(4,20,30)],400).save(f"{OUT}/pack_green.png")

# ---- meshes (OBJ). All centered, bounding box -0.5..0.5 each axis.
def write_obj(path, V, VT, VN, F):
    with open(path,"w") as f:
        f.write("# PING PRO generated\n")
        for v in V: f.write("v %.5f %.5f %.5f\n"%tuple(v))
        for t in VT: f.write("vt %.5f %.5f\n"%tuple(t))
        for n in VN: f.write("vn %.5f %.5f %.5f\n"%tuple(n))
        for tri in F: f.write("f "+" ".join("%d/%d/%d"%(a+1,a+1,a+1) for a in tri)+"\n")
def norm(a): a=np.asarray(a,float); l=np.linalg.norm(a); return a/l if l>0 else a
# head outline: blade shape, slightly wider above center, flat-ish bottom shoulders
M=160
def outline(t):
    # t in [0,2pi): superellipse-ish with upper bias
    c,s=math.cos(t),math.sin(t)
    p=2.25
    x=math.copysign(abs(c)**(2/p),c)*0.5
    y=math.copysign(abs(s)**(2/p),s)*0.5
    x*=1+0.04*s  # wider at top
    return x,y
pts=[outline(2*math.pi*i/M) for i in range(M)]
xs=[p[0] for p in pts]; ys=[p[1] for p in pts]
sx=1/(max(xs)-min(xs)); sy=1/(max(ys)-min(ys)); cy=(max(ys)+min(ys))/2
pts=[(x*sx,(y-cy)*sy) for x,y in pts]
open(f"{OUT}/head_outline.txt","w").write("\n".join("%.4f %.4f"%p for p in pts))
def head_mesh(path):
    # edge profile: rings (inset, z) along a rounded edge; z in [-0.5,0.5]
    K=6; prof=[]
    for k in range(K+1):
        a=-math.pi/2+math.pi*k/K
        prof.append((0.012*(1-math.cos(a)), 0.5*math.sin(a), (math.cos(a), math.sin(a))))
    # outward normals of outline
    nrm=[]
    for i in range(M):
        x0,y0=pts[i-1]; x1,y1=pts[(i+1)%M]
        nrm.append(norm((y1-y0, -(x1-x0))))
    V=[];VT=[];VN=[];F=[]
    def add(v,t,n): V.append(v);VT.append(t);VN.append(n); return len(V)-1
    ring=[]
    for (ins,z,(cn,sn)) in prof:
        r=[]
        for i,(x,y) in enumerate(pts):
            nx,ny=nrm[i][0],nrm[i][1]
            px,py=x-nx*ins, y-ny*ins
            r.append(add((px,py,z),(i/M,z+0.5),tuple(norm((nx*cn,ny*cn,sn)))))
        ring.append(r)
    for k in range(K):
        for i in range(M):
            a,b,c,d=ring[k][i],ring[k][(i+1)%M],ring[k+1][(i+1)%M],ring[k+1][i]
            F.append((a,c,b)); F.append((a,d,c))
    # caps (planar UV as seen from that side)
    for zsign in (1,-1):
        ins=0.012; idx=[]
        for i,(x,y) in enumerate(pts):
            nx,ny=nrm[i]
            px,py=x-nx*ins,y-ny*ins
            u=(px+0.5) if zsign>0 else (0.5-px)
            idx.append(add((px,py,0.5*zsign),(u,0.5+py),(0,0,zsign)))
        c=add((0,0,0.5*zsign),(0.5,0.5),(0,0,zsign))
        for i in range(M):
            a,b=idx[i],idx[(i+1)%M]
            F.append((c,a,b) if zsign>0 else (c,b,a))
    # orientation check: make sure triangles face outward (flip if needed)
    Va=np.array(V); out=[]
    for (a,b,c) in F:
        n=np.cross(Va[b]-Va[a],Va[c]-Va[a]); ctr=(Va[a]+Va[b]+Va[c])/3
        avgN=np.array(VN[a])+np.array(VN[b])+np.array(VN[c])
        out.append((a,b,c) if np.dot(n,avgN)>=0 else (a,c,b))
    write_obj(path,V,VT,VN,out)
head_mesh(f"{OUT}/head.obj")
def handle_mesh(path, kind):
    L=48; S=40
    V=[];VT=[];VN=[];F=[]
    def prof(t):  # t: 0 bottom .. 1 top ; returns width, thickness
        w,h=1.0,1.0
        if kind=="flare":
            e=max(0.0,(0.32-t)/0.32); w=1+0.34*e**1.6; h=1+0.12*e**1.6
        elif kind=="anatomic":
            w=1+0.16*math.exp(-((t-0.45)/0.2)**2); h=1.0
        else:
            w=1+0.02*(1-t)
        return w,h
    maxw=max(prof(i/L)[0] for i in range(L+1)); maxh=max(prof(i/L)[1] for i in range(L+1))
    rings=[]
    def sect(w,h):
        # rounded rectangle via superellipse n=4
        out=[]
        for j in range(S):
            a=2*math.pi*j/S; c,s=math.cos(a),math.sin(a)
            x=math.copysign(abs(c)**0.5,c)*w/2; z=math.copysign(abs(s)**0.5,s)*h/2
            out.append((x,z,norm((math.copysign(abs(c)**1.5,c)/w, math.copysign(abs(s)**1.5,s)/h))))
        return out
    for i in range(L+1):
        t=i/L; w,h=prof(t)
        # round the bottom end slightly
        tb=min(1,t/0.03); sc=0.9+0.1*math.sqrt(tb)
        y=t-0.5; r=[]
        for j,(x,z,(nx,nz)) in enumerate(sect(w*sc/maxw, h*sc/maxh)):
            V.append((x,y,z*1.0)); VT.append((j/S,t)); VN.append((nx,0,nz)); r.append(len(V)-1)
        rings.append(r)
    for i in range(L):
        for j in range(S):
            a,b,c,d=rings[i][j],rings[i][(j+1)%S],rings[i+1][(j+1)%S],rings[i+1][j]
            F.append((a,b,c)); F.append((a,c,d))
    for end,yy_,ny in ((0,-0.5,-1),(L,0.5,1)):
        V.append((0,yy_,0));VT.append((0.5,0.5));VN.append((0,ny,0)); c=len(V)-1
        base=[]
        for j in rings[end]:
            V.append(V[j]);VT.append(VT[j]);VN.append((0,ny,0)); base.append(len(V)-1)
        for j in range(S):
            a,b=base[j],base[(j+1)%S]
            F.append((c,a,b) if ny<0 else (c,b,a))
    Va=np.array(V); out=[]
    for (a,b,c) in F:
        n=np.cross(Va[b]-Va[a],Va[c]-Va[a]); avgN=np.array(VN[a])+np.array(VN[b])+np.array(VN[c])
        out.append((a,b,c) if np.dot(n,avgN)>=0 else (a,c,b))
    write_obj(path,V,VT,VN,out)
    return maxw,maxh
for k in ("flare","straight","anatomic"):
    print(k, handle_mesh(f"{OUT}/handle_{k}.obj",k))
