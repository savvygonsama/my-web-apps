# 탁구화 3D 모델 (.obj) 만들기: shoe_sole.obj · shoe_low.obj · shoe_high.obj
# 모양 표 (OUTLINE · PROFILE) 는 src/shared/ShoeModel.lua 와 같다. 기준 발 크기 fx = fz = 1
import numpy as np, os
OUT = os.path.dirname(os.path.abspath(__file__))
W, L, H = 1.0, 1.5, 0.48  # 기준 발 (fx = fz = 1). L = 끝 둥근 부분 뺀 길이
OUTLINE = [(0,0.5),(0.08,0.82),(0.25,1),(0.45,0.93),(0.65,0.8),(0.85,0.76),(0.97,0.66),(1,0.5)]
LOW  = [(0,0.16),(0.12,0.3),(0.3,0.48),(0.5,0.66),(0.62,0.86),(0.72,0.94),(0.9,0.9),(1,0.82)]
HIGH = [(0,0.16),(0.12,0.3),(0.3,0.48),(0.5,0.7),(0.62,1.25),(0.72,1.55),(0.92,1.55),(1,1.4)]
def lerpT(t,u):
    # 매끈한 곡선 (Catmull-Rom): 표 점마다 멈칫하지 않게
    n=len(t)
    for i in range(1,n):
        if u<=t[i][0]:
            a,b=t[i-1],t[i]; h=b[0]-a[0]; f=(u-a[0])/h
            def slope(k):
                if k<=0: return (t[1][1]-t[0][1])/(t[1][0]-t[0][0])
                if k>=n-1: return (t[n-1][1]-t[n-2][1])/(t[n-1][0]-t[n-2][0])
                return (t[k+1][1]-t[k-1][1])/(t[k+1][0]-t[k-1][0])
            m0,m1=slope(i-1)*h,slope(i)*h
            f2,f3=f*f,f*f*f
            return (2*f3-3*f2+1)*a[1]+(f3-2*f2+f)*m0+(-2*f3+3*f2)*b[1]+(f3-f2)*m1
    return t[-1][1]
def zOf(u): return -L/2+u*L   # zc 기준
def rings_loft(section, NU=60, NE=6, flat=False):
    """section(u) -> list of (x,y) closed-ish profile. 끝은 둥글게 오므린다"""
    rings=[]
    for k in range(NE,0,-1):   # 앞코 끝 (u=0 바깥)
        a=k/NE*np.pi/2; s=np.cos(a); pts=section(0); r=max(p[0] for p in pts)*0.45
        rings.append([(x*s,y*(1 if flat else 0.35+0.65*s),zOf(0)-r*np.sin(a)) for x,y in pts])
    for i in range(NU+1):
        u=i/NU; rings.append([(x,y,zOf(u)) for x,y in section(u)])
    for k in range(1,NE+1):    # 뒤꿈치 끝
        a=k/NE*np.pi/2; s=np.cos(a); pts=section(1); r=max(p[0] for p in pts)*0.3
        rings.append([(x*s,y*(1 if flat else 0.55+0.45*s),zOf(1)+r*np.sin(a)) for x,y in pts])
    return rings
def write(path, rings, closed_bottom):
    V=[p for r in rings for p in r]; n=len(rings[0]); F=[]
    for i in range(len(rings)-1):
        for j in range(n-1 if not closed_bottom else n):
            a=i*n+j; b=i*n+(j+1)%n; c=(i+1)*n+(j+1)%n; d=(i+1)*n+j
            F+= [(a,d,c),(a,c,b)]
    V=np.array(V); N=np.zeros_like(V)
    for f in F:
        nn=np.cross(V[f[1]]-V[f[0]],V[f[2]]-V[f[0]]); N[list(f)]+=nn
    N/=np.maximum(np.linalg.norm(N,axis=1,keepdims=True),1e-9)
    # 바깥을 보게: 면 방향 확인 (가운데에서 바깥)
    ctr=V.mean(0); flip=np.mean(np.sum((V-ctr)*N,axis=1))<0
    if flip: N=-N; F=[(a,c,b) for a,b,c in F]
    lo,hi=V.min(0),V.max(0)
    with open(path,'w') as f:
        for v in V: f.write("v %.5f %.5f %.5f\n"%tuple(v))
        for v in N: f.write("vn %.5f %.5f %.5f\n"%tuple(v))
        f.write("vt 0 0\n")
        for a,b,c in F: f.write("f %d/1/%d %d/1/%d %d/1/%d\n"%(a+1,a+1,b+1,b+1,c+1,c+1))
    return lo,hi
def sole_section(u):
    w=W*lerpT(OUTLINE,u)/2; return [(w,0),(w,0.5),(w,1),(-w,1),(-w,0.5),(-w,0),(0,0)]
def upper_section(prof):
    def f(u):
        uw=W*lerpT(OUTLINE,u)*0.9/2; hT=H*lerpT(prof,u); h1=hT*0.62
        pts=[(uw,0),(uw,h1*0.5)]
        for k in range(17):
            a=k/16*np.pi; pts.append((uw*np.cos(a)**1 if True else 0, h1+(hT-h1)*np.sin(a)))
        # 모서리를 조금 각지게 (초타원)
        pts=pts[:2]+[(np.sign(np.cos(a))*uw*abs(np.cos(a))**0.7, h1+(hT-h1)*abs(np.sin(a))**0.7) for a in np.linspace(0,np.pi,17)]+[(-uw,h1*0.5),(-uw,0)]
        return pts
    return f
for name,fn,cb in [("shoe_sole",sole_section,True),("shoe_low",upper_section(LOW),False),("shoe_high",upper_section(HIGH),False)]:
    lo,hi=write(f"{OUT}/{name}.obj",rings_loft(fn,flat=cb),cb)
    c=(lo+hi)/2; print(name,"size",np.round(hi-lo,4),"center",np.round(c,4))
