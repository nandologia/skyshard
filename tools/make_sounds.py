"""Stand-in sound effects and music, synthesised. ArtCraft versions can replace any file in assets/sfx by name."""
import numpy as np, wave, os
from concurrent.futures import ProcessPoolExecutor
R=32000; OUT=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','assets','sfx')
def T(d): return np.arange(int(R*d))/R
def nz(d,s=0): return np.random.default_rng(s).standard_normal(int(R*d))
def lp(x,f):
    X=np.fft.rfft(x); k=np.fft.rfftfreq(len(x),1/R); return np.fft.irfft(X/(1+(k/f)**4),len(x))
def hp(x,f): return x-lp(x,f)
def env(d,a=.004,k=8): t=T(d); return np.minimum(t/a,1)*np.exp(-k*t)
def sweep(d,f0,f1,k=4): t=T(d); f=f1+(f0-f1)*np.exp(-k*t/d); return np.sin(2*np.pi*np.cumsum(f)/R)
def save(n,x,g=.8):
    x=x/np.abs(x).max()*g; f=min(200,len(x)//4); x[-f:]*=np.linspace(1,0,f)
    with wave.open(os.path.join(OUT,n+'.wav'),'wb') as w: w.setnchannels(1); w.setsampwidth(2); w.setframerate(R); w.writeframes((x*32767).astype('<i2').tobytes())
def chord(fs,d,k=3): t=T(d); return sum(np.sin(2*np.pi*f*t)*np.exp(-k*t)/(i+1)**.5 for i,f in enumerate(fs))
def note(n): return 440*2**((n-69)/12)
def music():
    bar=4.0; prog=[(45,52,57,60,64),(41,48,57,60,65),(43,50,55,59,62),(40,47,55,59,64),(45,52,57,60,64),(38,45,53,57,62),(41,48,53,57,60),(40,47,56,59,64)]; L=bar*len(prog); x=np.zeros(int(R*(L+4))); rn=np.random.default_rng(5)
    for b,c in enumerate(prog):
        d=bar+3.5; t=T(d); e=np.minimum(t/1.6,1)*np.minimum((d-t)/2.5,1); s=int(b*bar*R)
        for n in c: f=note(n); v=sum(np.sin(2*np.pi*f*h*(1+dt)*t+rn.uniform(0,6))/h**1.7 for h in(1,2,3) for dt in(-.0025,.0025)); x[s:s+len(t)]+=v*e*.12
        t=T(bar); x[s:s+len(t)]+=np.sin(2*np.pi*note(c[0]-12)*t)*np.minimum(t/.1,1)*np.exp(-.5*t)*.45
        for k in range(8): n=c[[2,3,4,3,2,4,3,1][k]]+12; p=T(1.6); q=s+int(k*.5*R); x[q:q+len(p)]+=np.sin(2*np.pi*note(n)*p+1.4*np.sin(2*np.pi*note(n)*2*p)*np.exp(-5*p))*np.exp(-3.4*p)*.10
        for k in (0,1.5,2,3.5): p=T(.5); q=s+int(k*R); x[q:q+len(p)]+=sweep(.5,95,42,6)*np.exp(-9*p)*.5
    n=int(R*L); x[:len(x)-n]+=x[n:]; save('music',lp(x[:n],5200),.6)
def sfx():
    save('bullet',hp(nz(.12,1),700)*env(.12,.001,38)+.5*sweep(.12,420,90)*env(.12,.001,30),.5); save('beam',(sweep(.3,1500,620)+.5*sweep(.3,2250,930))*env(.3,.01,9),.35); save('lance',(sweep(.8,900,110)+.6*lp(nz(.8,2),900))*env(.8,.01,4.5),.7)
    save('acid',lp(nz(.25,3),1500)*env(.25,.01,14)+.6*sweep(.25,300,620)*env(.25,.01,12),.4); save('shell',lp(nz(.6,4),420)*env(.6,.002,9)+sweep(.6,150,38)*env(.6,.002,7),.8); save('slam',lp(nz(.35,5),500)*env(.35,.002,12)+sweep(.35,130,45)*env(.35,.002,11),.6)
    save('slash',hp(nz(.22,6),2200)*env(.22,.02,16)*.6+sweep(.22,2400,900)*env(.22,.005,18)*.5,.4); save('melee',hp(lp(nz(.12,7),3000),500)*env(.12,.002,34),.35)
    save('boom',lp(nz(1.1,8),700)*env(1.1,.002,4.5)+.9*sweep(1.1,120,28)*env(1.1,.002,4),.85); save('die_big',lp(nz(1.8,9),520)*env(1.8,.002,2.6)+sweep(1.8,95,22)*env(1.8,.002,2.4)+.3*hp(nz(1.8,10),2500)*env(1.8,.1,5),.95)
    save('die_concord',lp(nz(.5,11),1300)*env(.5,.002,9)+.5*sweep(.5,260,50)*env(.5,.002,8),.6); save('die_brood',lp(nz(.45,12),1000)*env(.45,.01,9)*(1+.8*np.sin(2*np.pi*34*T(.45)))+.5*sweep(.45,700,140)*env(.45,.01,9),.5); save('die_choir',chord([1180,1770,2490,3320],.8,6)+.3*hp(nz(.8,13),4000)*env(.8,.002,14),.45)
    save('click',sweep(.05,1300,900)*env(.05,.001,70),.3); save('order',np.concatenate([sweep(.06,620,620)*env(.06,.002,30),sweep(.09,930,930)*env(.09,.002,28)]),.3); save('error',np.sign(np.sin(2*np.pi*150*T(.18)))*env(.18,.004,10),.22); save('place',lp(nz(.3,14),600)*env(.3,.002,12)+sweep(.3,200,80)*env(.3,.002,12),.5)
    save('done',np.concatenate([chord([523,1046],.13,8),chord([784,1568],.5,6)]),.4); save('study',np.concatenate([chord([523,1046],.12,6),chord([659,1318],.12,6),chord([784,1568],.12,6),chord([1046,1568,2093],1.0,4)]),.45); save('trained',chord([660,990],.25,12),.3)
    a=np.sin(2*np.pi*440*T(.2))*env(.2,.004,5); b=np.sin(2*np.pi*330*T(.3))*env(.3,.004,6); save('alert',np.concatenate([a,b,a,b]),.45); save('wave',np.concatenate([(sweep(.7,110,165,1)+.5*sweep(.7,220,330,1)+.3*sweep(.7,331,497,1))*np.minimum(T(.7)/.1,1)]*2),.6); save('ping',chord([1318,1975],.6,6),.4)
    save('win',np.concatenate([chord([note(n) for n in c],d,k) for c,d,k in(((60,64,67),.3,3),((60,65,69),.3,3),((62,67,71),.3,3),((60,64,67,72,76),2.2,1.2))]),.6); save('lose',np.concatenate([chord([note(n) for n in c],d,k) for c,d,k in(((57,60,64),.5,2),((55,58,62),.5,2),((53,56,60),.5,2),((45,52,57,60),2.2,1.2))]),.6)
if __name__=='__main__':
    with ProcessPoolExecutor(2) as p: [f.result() for f in(p.submit(music),p.submit(sfx))]
