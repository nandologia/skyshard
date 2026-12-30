"""Tileable surface textures for Skyshard. Deterministic; rerun any time.
usage: python3 tools/make_textures.py"""
import numpy as np, os
from PIL import Image
OUT=os.path.join(os.path.dirname(__file__),'..','assets','tex')
N=1024
rng=np.random.default_rng(7)
def spectral(n,beta,lo=1,hi=None,seed=0):
    """Periodic noise with a power-law spectrum (tileable by construction)."""
    r=np.random.default_rng(seed); w=np.fft.rfft2(r.standard_normal((n,n)))
    fy=np.fft.fftfreq(n)[:,None]*n; fx=np.fft.rfftfreq(n)[None]*n
    f=np.hypot(fx,fy); a=np.where((f>=lo)&(f<=(hi or n)),1/np.maximum(f,1)**beta,0)
    x=np.fft.irfft2(w*a,(n,n)); x-=x.min(); return x/x.max()
def worley(n,cells,seed=0,jitter=.9):
    r=np.random.default_rng(seed); p=(np.stack(np.meshgrid(np.arange(cells),np.arange(cells),indexing='ij'),-1)+.5+(r.random((cells,cells,2))-.5)*jitter)
    ident=r.random((cells,cells))
    g=np.stack(np.meshgrid(np.arange(n),np.arange(n),indexing='ij'),-1)*cells/n
    c=np.floor(g).astype(int); d1=np.full((n,n),9.);d2=d1.copy();idx=np.zeros((n,n))
    for i in (-1,0,1):
        for j in (-1,0,1):
            q=c+[i,j]; m=q%cells; pt=p[m[...,0],m[...,1]]+(q-m)
            d=np.hypot(*(np.moveaxis(pt-g,-1,0)))
            near=d<d1; d2=np.where(near,d1,np.minimum(d2,d)); idx=np.where(near,ident[m[...,0],m[...,1]],idx); d1=np.where(near,d,d1)
    return d1,d2,idx
def sstep(a,b,x): t=np.clip((x-a)/(b-a),0,1); return t*t*(3-2*t)
def warp(img,amt,seed):
    a=(spectral(N,1.6,2,40,seed)-.5)*amt; b=(spectral(N,1.6,2,40,seed+1)-.5)*amt
    y,x=np.mgrid[0:N,0:N]; return img[(y+a).astype(int)%N,(x+b).astype(int)%N]
def normal(h,s):
    dx=(np.roll(h,-1,1)-np.roll(h,1,1))*s; dy=(np.roll(h,-1,0)-np.roll(h,1,0))*s
    n=np.stack([-dx,dy,np.ones_like(h)],-1); n/=np.linalg.norm(n,axis=-1,keepdims=True); return n*.5+.5
def save(name,a,size=None):
    im=Image.fromarray((np.clip(a,0,1)*255+.5).astype(np.uint8))
    if size: im=im.resize((size,size),Image.LANCZOS)
    im.save(os.path.join(OUT,name+'.png'))
def ramp(t,stops):
    xs=[s[0] for s in stops]; return np.stack([np.interp(t,xs,[s[1][k] for s in stops]) for k in range(3)],-1)
def ground(name,h,col,ns,rough):
    save(name+'_a',np.concatenate([col,h[...,None]],-1)); n=normal(h,ns); save(name+'_n',np.concatenate([n[...,:2],rough[...,None]],-1))

# moss plain: clumped growth over dark soil
f=spectral(N,1.1,3,None,1); fine=spectral(N,.35,30,None,2); d1,d2,_=worley(N,22,3); cl=warp(1-sstep(0,.75,d1),50,5)
h=np.clip(.45*f+.35*cl+.28*fine,0,1)
moss=ramp(h,[(0,(.055,.07,.06)),(.4,(.10,.17,.12)),(.62,(.19,.29,.17)),(.85,(.36,.44,.22)),(1,(.55,.58,.30))])
ground('moss',h,moss,9,np.clip(.95-.2*h,0,1))
# packed dirt with pebbles and cracks
f=spectral(N,1.3,2,None,11); d1,d2,i=worley(N,34,12); peb=(1-sstep(.12,.42,d1))*(i>.8); e1,e2,_=worley(N,9,13); crack=warp(1-sstep(0,.045,e2-e1),46,14)
h=np.clip(.5*f+.22*peb-.35*crack+.22*spectral(N,.4,40,None,15)+.1,0,1)
dirt=ramp(h,[(0,(.07,.055,.06)),(.35,(.20,.155,.14)),(.65,(.36,.285,.24)),(1,(.60,.52,.46))])*(1-.55*crack[...,None])
ground('dirt',h,dirt,10,np.clip(.92-.25*peb,0,1))
# strata rock for cliffs
y=np.mgrid[0:N,0:N][0]/N; w=spectral(N,1.7,1,None,21); st=.5+.5*np.sin(2*np.pi*(y*7+w*2.4)); st2=.5+.5*np.sin(2*np.pi*(y*23+w*5))
e1,e2,i=worley(N,8,22); fac=warp(np.clip(e2-e1,0,1)**.55,70,23); h=np.clip(.12*st+.07*st2+.55*fac+.38*spectral(N,.9,6,None,24),0,1)
rock=ramp(h,[(0,(.05,.05,.075)),(.4,(.17,.165,.21)),(.7,(.33,.31,.36)),(1,(.62,.58,.60))])*(1+.12*(st[...,None]-.5)*np.array([1.4,.7,-.2]))
ground('rock',h,rock,13,np.clip(.85-.2*h,0,1))
# ancient plaza paving
c=8; g=np.mgrid[0:N,0:N]*c/N; row=np.floor(g[0]); u=(g[1]+.5*(row%2))%1; v=g[0]%1
edge=np.minimum(np.minimum(u,1-u),np.minimum(v,1-v)); gap=sstep(.02,.07,warp(edge,8,31)); tid=np.random.default_rng(3).random((c,c+1))[row.astype(int),np.floor(g[1]+.5*(row%2)).astype(int)%c]
ins=np.abs(edge-.17); glyph=(1-sstep(.008,.02,ins))
wear=spectral(N,1.2,3,None,32); h=np.clip(.62*gap+.15*tid+.2*wear-.14*glyph,0,1)
pave=ramp(np.clip(.2*tid+.8*wear,0,1),[(0,(.15,.15,.19)),(.5,(.29,.285,.33)),(1,(.47,.46,.49))])*(.35+.65*gap[...,None])*(1-.35*glyph[...,None])
ground('pave',h,pave,12,np.clip(.8-.35*wear,0,1))

# detail maps for models: RG normal, B roughness offset, A albedo variation
def detail(name,h,ns,rough,var): n=normal(h,ns); save(name,np.dstack([n[...,0],n[...,1],rough,var]),512)
g=np.mgrid[0:N,0:N]/N; lines=np.zeros((N,N)); r=np.random.default_rng(5)
def panels(x0,y0,x1,y1,d):
    if d==0 or min(x1-x0,y1-y0)<90: 
        lines[y0:y0+4,x0:x1]=1; lines[y0:y1,x0:x0+4]=1; tone[y0:y1,x0:x1]=r.random()
        if r.random()<.55:
            for cx in (x0+16,x1-16):
                for cy in (y0+16,y1-16): yy,xx=np.ogrid[:N,:N]; rivet[(yy-cy)**2+(xx-cx)**2<18]=1
        return
    if (x1-x0)>(y1-y0): m=int(x0+(x1-x0)*r.uniform(.35,.65)); panels(x0,y0,m,y1,d-1); panels(m,y0,x1,y1,d-1)
    else: m=int(y0+(y1-y0)*r.uniform(.35,.65)); panels(x0,y0,x1,m,d-1); panels(x0,m,x1,y1,d-1)
tone=np.zeros((N,N)); rivet=np.zeros((N,N)); panels(0,0,N,N,6)
gr=spectral(N,1.4,2,None,41); s=np.zeros((N,N))
for _ in range(260):
    x,y0=r.integers(0,N,2); L=r.integers(20,140); a=r.uniform(0,6.28); t=np.arange(L); s[(y0+np.sin(a)*t).astype(int)%N,(x+np.cos(a)*t).astype(int)%N]=r.uniform(.4,1)
detail('d_metal',.5+.06*tone-.35*lines+.2*rivet+.03*gr-.05*s,5,np.clip(.3+.55*gr+.15*tone-.25*s,0,1),np.clip(.62+.22*tone+.22*(gr-.5)-.4*lines+.2*s,0,1))
d1,d2,i=worley(N,13,51); cell=warp(np.clip((d2-d1)*1.6,0,1),40,52); d3,d4,_=worley(N,48,53); pore=1-sstep(.05,.3,d3); vein=1-sstep(0,.1,cell)
detail('d_chitin',.55*np.sqrt(cell)+.12*spectral(N,.8,10,None,54)-.1*pore,7,np.clip(.55-.45*cell+.3*vein,0,1),np.clip(.45+.45*cell+.12*(i-.5)-.15*pore,0,1))
e1,e2,i=worley(N,7,61); fc=np.clip(e2-e1,0,1); k=worley(N,19,62); gx=i*6.28; plane=(np.sin(gx)*g[0]+np.cos(gx)*g[1])*2.2
detail('d_crystal',plane+.15*k[2]+.1*sstep(0,.06,fc),2.2,np.clip(.15+.3*spectral(N,1.2,3,None,63),0,1),np.clip(.5+.35*i+.3*(1-sstep(0,.05,fc)),0,1))
save('noise',np.dstack([spectral(N,1.5,2,None,71),spectral(N,1.0,6,None,72),worley(N,12,73)[0].clip(0,1)]),512)
