from kit import *
def rock(seed,s):
    m=Model(); bm=bmesh.new(); bmesh.ops.create_icosphere(bm,subdivisions=3,radius=1); rn=random.Random(seed); cuts=[V((rn.gauss(0,1),rn.gauss(0,1),rn.gauss(.2,.8))).normalized() for _ in range(13)]
    for v in bm.verts:
        d=v.co.normalized(); r=min([rn2/max(.05,d.dot(c)) for c,rn2 in zip(cuts,[.72+.2*math.sin(i*seed+1) for i in range(13)]) if d.dot(c)>.05]+[1.15]); v.co=d*r*(1+.06*noise.noise(d*4+V((seed,0,0)))); v.co=V((v.co.x*s[0],v.co.y*s[1],v.co.z*s[2]+s[2]*.45))
    m.put(bm,'rock',bev=0); return m
def crystals():
    m=Model(); rn=random.Random(4); m.gem((0,0,-.15),(.05,.05,1.75),.36,'crystal',6,.6,seed=1)
    for i in range(7): a=i*TAU/7; L=rn.uniform(.6,1.25); m.gem((math.cos(a)*.2,math.sin(a)*.2,-.1),(math.cos(a)*(.45+L*.3),math.sin(a)*(.45+L*.3),L),rn.uniform(.14,.24),'crystal',6,.6,seed=i+9)
    return m
def vent():
    m=Model(); m.lathe([(1.7,-.05),(1.45,.25),(1.05,.5),(.85,.45),(.7,.1)],'rock',n=17,smooth=True,star=.07); m.lathe([(.8,.18),(0,.2)],'essence',n=17,bev=0); [m.gem((math.cos(i*1.26)*1.2,math.sin(i*1.26)*1.2,.1),(math.cos(i*1.26)*1.45,math.sin(i*1.26)*1.45,.8+.2*(i%2)),.14,'essence',5,seed=i) for i in range(5)]; return m
def tree(seed):
    m=Model(); rn=random.Random(seed); H=rn.uniform(2.6,3.4); m.tube([(0,0,-.1),(.12,.05,H*.4),(-.08,.1,H*.75),(.05,0,H)],[.26,.17,.13,.06],'bark',8,4)
    for i in range(6): a=i*2.4; z=H*(.62+.07*i); L=(1.35-.12*i); c,s=math.cos(a),math.sin(a); m.tube([(0,0,z-.3),(c*L*.5,s*L*.5,z),(c*L,s*L,z-.05)],[.07,.05,.02],'bark',6,3); m.lathe([(L*.78,-.12),(L*.62,.1),(L*.3,.24),(0,.28)],'leaf',(c*L*.72,s*L*.72,z),11,(rn.uniform(-14,14),rn.uniform(-14,14),0),star=.13,bev=0,flap=lambda p:.35)
    return m
def shroom():
    m=Model()
    for i,(x,y,h,r) in enumerate(((0,0,.9,.42),(.4,.2,.55,.28),(-.3,.32,.42,.22))): m.tube([(x,y,-.05),(x+.05,y,h*.6),(x,y,h)],[.08,.06,.07],'bark',7,3); m.lathe([(0,.0),(r*.95,-.06),(r,.02),(r*.7,.18),(0,.27)],'spore',(x,y,h),16,smooth=True)
    return m
def grass():
    m=Model(); rn=random.Random(1)
    for i in range(9):
        a=rn.uniform(0,6.28); x,y=rn.uniform(-.22,.22),rn.uniform(-.22,.22); h=rn.uniform(.25,.5); c,s=math.cos(a),math.sin(a); bm=bmesh.new(); w=.035
        q=[bm.verts.new((x-s*w,y+c*w,0)),bm.verts.new((x+s*w,y-c*w,0)),bm.verts.new((x+c*h*.18+s*w*.6,y+s*h*.18-c*w*.6,h*.6)),bm.verts.new((x+c*h*.18-s*w*.6,y+s*h*.18+c*w*.6,h*.6)),bm.verts.new((x+c*h*.5,y+s*h*.5,h))]; bm.faces.new(q[:4]); bm.faces.new((q[3],q[2],q[4])); m.put(bm,'leaf',bev=0,flap=lambda p:p.z*2)
    return m
def obelisk():
    m=Model(); m.lathe([(3.0,0),(2.9,.25),(2.3,.4),(2.2,.75),(1.5,.9),(1.4,1.2),(0,1.25)],'rock',n=8,r=(0,0,22.5),bev=.07); m.gem((0,0,2.1),(0,0,9.0),1.15,'essence',7,.42,seed=8)
    for i in range(4): M=Matrix.Rotation((i+.5)*TAU/4,4,'Z'); m.fin([(2.5,.3),(2.7,1.6),(2.2,3.4),(1.7,4.2),(1.9,3.0),(1.9,1.4),(1.8,.4)],0,.42,'rock',M,bev=.07); m.fin([(2.62,1.2),(2.72,1.6),(2.3,3.1),(2.1,3.2),(2.35,1.5)],0,.5,'essence',M,bev=.03)
    [m.gem((math.cos(i*TAU/5)*1.9,math.sin(i*TAU/5)*1.9,4.6+i%2*.8),(math.cos(i*TAU/5)*2.0,math.sin(i*TAU/5)*2.0,5.8+i%2*.8),.2,'essence',5,seed=i) for i in range(5)]; return m
ALL=dict(rock1=lambda:rock(1,(1,1,.8)),rock2=lambda:rock(5,(1.5,1,1.1)),rock3=lambda:rock(9,(.8,.9,1.6)),crystals=crystals,vent=vent,tree1=lambda:tree(1),tree2=lambda:tree(6),shroom=shroom,grass=grass,obelisk=obelisk)
AIR=[]
