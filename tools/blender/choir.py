from kit import *
def acolyte():
    m=Model(); m.lathe([(0,.12),(.2,.3),(.3,.62),(.2,.82),(0,.86)],'hull',n=8,bev=.02); m.gem((0,0,.7),(0,0,1.2),.17,'glow',6,.5); m.ring((0,0,.62),.38,.035,'accent',24,6); m.fin([(-.1,.55),(-.35,.7),(-.62,1.15),(-.3,.95),(0,.85)],.2,.05,'team',mir=True); m.tube([(.3,.05,.66),(.46,.3,.6),(.3,.55,.5)],[.05,.045,.015],'accent',6,4,mir=True); m.gem((0,0,.3),(0,0,-.02),.09,'glow',5); return m
def sentinel():
    m=Model(); m.lathe([(0,.1),(.12,.35),(.22,.8),(.36,1.25),(.24,1.42),(0,1.46)],'hull',n=8,bev=.02); m.slab([(-.16,0),(.16,0),(.24,.5),(0,.62),(-.24,.5)],0,.07,'team',.04,at((0,.26,.88),78,0,0)); m.gem((0,.2,1.05),(0,.42,1.2),.1,'glow',6)
    m.fin([(-.06,1.4),(.18,1.45),(.22,1.66),(.02,1.98),(-.3,2.1),(-.16,1.7)],0,.2,'hull',bev=.05); m.box((0,.19,1.6),(.14,.06,.05),'glow',bev=.01); m.slab([(.0,-.2),(.38,-.3),(.62,-.05),(.4,.24),(0,.2)],0,.14,'accent',.08,at((.24,0,1.28),0,18,0),mir=True)
    m.fin([(-.1,.12),(.1,-.12),(.75,-.1),(1.45,.05),(.8,.14)],.56,.045,'glow',at((0,.2,.95)),mir=True,bev=.02); m.fin([(-.2,.14),(.12,-.16),(.36,-.12),(.3,.16)],.56,.12,'accent',at((0,.2,.95)),mir=True); m.tube([(.42,0,1.25),(.6,-.02,1.05),(.56,.2,.95)],[.08,.06,.07],'dark',7,3,mir=True); m.fin([(-.12,1.2),(-.3,1.3),(-.8,1.9),(-.5,1.2),(-.2,.7)],.14,.04,'team',mir=True); [m.gem((s*.18,-.05,.5),(s*.26,-.12,.0),.07,'glow',5) for s in(1,-1)]; return m
def prism():
    m=Model(); m.gem((0,0,.35),(0,0,1.75),.36,'glow',6,.55,seed=2); [m.ring((0,0,z),R,.05,'accent',28,6,rt=(t,0,0)) for z,R,t in((1.1,.55,12),(.8,.44,-14))]
    for i in range(3): a=i*TAU/3+TAU/4; M=Matrix.Rotation(a-TAU/4,4,'Z'); m.fin([(.38,.45),(.6,.9),(.56,1.5),(.3,2.05),(.42,1.4),(.42,.9)],0,.13,'hull',M,bev=.03); m.fin([(.52,.85),(.62,.95),(.58,1.4),(.5,1.45)],0,.17,'team',M,bev=.02)
    m.lathe([(0,.0),(.16,.2),(.22,.42),(.1,.5)],'hull',n=8); return m
def monolith():
    m=Model()
    for i in range(4):
        a=TAU*(i/4+1/8); c,s=math.cos(a),math.sin(a); ph=(0 if i in(0,2) else .5); sw=lambda p,c=c,s=s:max(0,min(1,(math.hypot(p.x,p.y)-.4)/1.0)); m.tube([(c*.35,s*.35,1.3),(c*.95,s*.95,1.75),(c*1.2,s*1.2,.9),(c*1.35,s*1.35,.0)],[.16,.14,.1,.03],'accent',7,5,swing=sw,phase=ph); m.gem((c*.93,s*.93,1.55),(c*1.02,s*1.02,2.15),.15,'glow',5,seed=i,swing=.3,phase=ph); m.tube([(c*.7,s*.7,1.55),(c*1.02,s*1.02,1.8),(c*1.2,s*1.2,1.2)],[.1,.2,.06],'hull',7,3,flat=.8,swing=.35,phase=ph)
    m.lathe([(0,.95),(.5,1.15),(.62,1.5),(.4,1.75)],'hull',n=8,bev=.04); m.ring((0,0,1.45),.64,.06,'team',28)
    m.box((0,0,2.5),(.8,.62,1.7),'hull',taper=(.55,.55),bev=.06); m.fin([(.0,1.75),(.36,1.8),(.24,3.0),(.0,3.0)],0,.3,'glow',bev=.03); m.gem((0,0,3.2),(0,0,4.0),.24,'glow',6,.4,seed=5); m.ring((0,0,3.45),.42,.045,'accent',26,6); m.fin([(-.25,1.9),(.1,1.8),(.05,3.3),(-.2,3.7)],.42,.09,'team',mir=True); return m
def seraph():
    m=Model(); fl=lambda p:max(0,(abs(p.x)-.2)/1.5)*.7; m.fin([(1.0,0),(.4,.16),(-.4,.12),(-1.0,.0),(-.4,-.12),(.4,-.14)],0,.3,'hull',bev=.06); m.gem((0,.15,.1),(0,-.5,.34),.17,'glow',6)
    for i,(y,L,dz) in enumerate(((.25,1.55,.28),(-.05,1.3,.12),(-.35,1.0,-.02))): m.slab([(.16,y+.12),(L*.6,y+.1),(L,y-.3-i*.12),(L*.62,y-.16),(.16,y-.12)],0,.05,('hull','team','hull')[i],.03,at((0,0,dz*.4),0,-10+i*5,0),mir=True,flap=fl,bev=.015); m.gem((L*.55,y-.02,dz+.02),(L*.92,y-.25-i*.1,dz+.06),.06,'glow',5,mir=True,flap=fl)
    m.ring((0,-.05,.05),.5,.035,'accent',28,6,rt=(12,0,0)); m.fin([(-.6,.05),(-1.35,.5),(-1.5,.45),(-1.0,-.05)],.0,.05,'accent'); return m
def dais(m,R,n=8,h=.25): m.lathe([(R,0),(R*.97,h*.5),(R*.86,h),(0,h)],'dark',n=n,r=(0,0,180/n),bev=.04); m.lathe([(R*.82,h),(R*.78,h+.1),(0,h+.1)],'hull',n=n,r=(0,0,180/n),bev=.03); m.ring((0,0,h+.1),R*.8,.05,'accent',max(24,n*4),6)
def horns(m,n,R,h,mat='hull',th=.2,off=0,lean=.55,team=True):
    for i in range(n):
        M=Matrix.Rotation((i+off)*TAU/n,4,'Z'); m.fin([(R,.2),(R+.16,h*.35),(R*(.6+.4*lean),h*.8),(R*lean*.8,h*1.05),(R*lean*.85,h*.75),(R*.72,h*.35),(R*.7,.2)],0,th,mat,M,bev=.05)
        if team: m.fin([(R+.03,h*.22),(R+.15,h*.36),(R*(.7+.3*lean),h*.68),(R*.8,h*.5)],0,th*1.25,'team',M,bev=.03)
def hq():
    m=Model(); dais(m,3.0,8,.35); m.lathe([(2.2,.45),(2.0,.8),(1.4,1.05),(1.2,1.6),(1.35,1.8)],'hull',n=8,r=(0,0,22.5),bev=.06); m.gem((0,0,1.3),(0,0,5.6),1.05,'glow',7,.45,seed=4); [m.ring((0,0,z),R,.1,'accent',40,6,rt=(t,t*.6,0)) for z,R,t in((2.9,1.55,9),(3.7,1.25,-11))]; horns(m,4,2.55,4.0,off=.5,th=.36)
    for i in range(4): a=i*TAU/4; c,s=math.cos(a),math.sin(a); m.gem((c*2.3,s*2.3,.4),(c*2.35,s*2.35,1.9),.28,'glow',6,.5,seed=i); m.lathe([(.42,.3),(.36,.6),(.2,.7)],'accent',(c*2.3,s*2.3,.1),8)
    return m
def supply():
    m=Model(); dais(m,1.42,6,.2); m.gem((0,0,.7),(0,0,2.7),.4,'glow',6,.5,seed=1); horns(m,3,1.05,1.7,th=.2); m.ring((0,0,1.6),.72,.05,'accent',30,6,rt=(10,0,0)); return m
def barracks():
    m=Model(); dais(m,1.95,8); m.lathe([(1.5,.35),(1.4,1.3),(1.05,1.7),(.9,1.75)],'hull',n=8,r=(0,0,22.5),bev=.06); m.lathe([(.95,1.7),(.7,2.2),(0,2.5)],'glow',n=8,r=(0,0,22.5),bev=.03); m.ring((0,0,1.5),1.32,.08,'accent',32,6); m.fin([(1.0,.3),(1.75,.3),(1.7,1.6),(1.3,2.2),(1.0,1.7)],.55,.2,'hull',mir=True,bev=.05); m.slab([(-.42,0),(.42,0),(.42,1.0),(0,1.4),(-.42,1.0)],0,.1,'glow',.02,at((0,1.5,.35),90,0,0)); horns(m,2,1.55,2.8,off=.0,th=.3); [m.gem((s*1.35,-1.05,.3),(s*1.4,-1.1,1.8),.2,'glow',5,seed=3) for s in(1,-1)]; return m
def extractor():
    m=Model(); dais(m,1.85,6,.18); m.lathe([(1.0,.25),(.8,.6),(.86,.75)],'hull',n=6,bev=.04); m.gem((0,0,1.0),(0,0,2.1),.38,'glow',6,.5,seed=6); horns(m,3,1.5,2.3,th=.26,off=.5); [m.ring((0,0,1.5),R,.06,'accent',32,6,rt=(t,0,0)) for R,t in((.75,18),(.95,-14))]; return m
def academy():
    m=Model(); dais(m,1.95,12); m.lathe([(1.45,.35),(1.35,.7),(1.15,.8)],'hull',n=12,bev=.04)
    for i in range(6): a=i*TAU/6; c,s=math.cos(a),math.sin(a); m.lathe([(.16,0),(.11,.12),(.1,1.35),(.17,1.5)],'hull',(c*1.25,s*1.25,.7),8); m.gem((c*1.25,s*1.25,2.25),(c*1.25,s*1.25,2.8),.13,'glow',5,seed=i)
    m.ring((0,0,2.25),1.27,.13,'team',36,6,flat=.8); m.blob((0,0,1.7),(.5,.5,.5),'glow',3,0); [m.ring((0,0,1.7),R,.045,'accent',36,6,rt=t) for R,t in((.66,(70,0,20)),(.76,(20,60,0)),(.86,(-40,30,0)))]; m.lathe([(.5,.7),(.3,.9),(.22,1.2)],'accent',n=10); return m
def turret():
    m=Model(); dais(m,1.0,6,.18); horns(m,3,.72,1.5,th=.16,lean=.4); m.lathe([(.4,.2),(.2,.6),(.16,1.3)],'hull',n=8); m.d={'turret':1}; m.gem((0,-.35,1.9),(0,1.0,1.9),.27,'glow',6,.4,seed=7); m.ring((0,.1,1.9),.45,.06,'accent',26,6,rt=(90,0,0)); m.fin([(-.4,1.75),(-.1,1.5),(.7,1.62),(-.1,1.75)],0,.14,'hull'); m.fin([(-.4,2.05),(-.1,2.4),(.7,2.18),(-.1,2.08)],0,.14,'team'); return m
def foundry():
    m=Model(); dais(m,1.98,8); m.lathe([(1.45,.35),(1.25,.9),(.95,1.1)],'hull',n=8,r=(0,0,22.5),bev=.05); m.blob((0,0,2.2),(.62,.62,.62),'glow',3,0); [m.ring((0,0,2.2),R,.09,mt,40,6,rt=t) for R,t,mt in((1.15,(65,0,15),'accent'),(1.4,(20,50,0),'hull'),(.9,(-50,20,0),'team'))]; horns(m,4,1.7,3.0,th=.3,off=.5,lean=.75); return m
ALL=dict(acolyte=acolyte,sentinel=sentinel,prism=prism,monolith=monolith,seraph=seraph,choir_hq=hq,choir_supply=supply,choir_barracks=barracks,choir_extractor=extractor,choir_academy=academy,choir_turret=turret,choir_foundry=foundry)
AIR=['seraph']
