# Musica d'atmosfera originale per il video della nebbia: bordone, voci lente, vento, gocce lontane.
import numpy as np, wave, sys
from scipy.signal import butter, sosfilt, fftconvolve
S=48000; D=float(sys.argv[1]) if len(sys.argv)>1 else 22.; N=int(S*D); t=np.arange(N)/S; r=np.random.default_rng(7)
def lp(x,f,o=2): return sosfilt(butter(o,f,'low',fs=S,output='sos'),x)
def bp(x,a,b): return sosfilt(butter(2,[a,b],'band',fs=S,output='sos'),x)
def hz(m): return 440*2**((m-69)/12)
out=np.zeros((2,N))
# bordone: re basso e la, che si muovono appena
for m,g in((26,.30),(38,.22),(45,.10)):
    for c in(0,1):
        for d in(-.13,.09):
            f=hz(m)*(1+d*.004*(1 if c else -1)); ph=2*np.pi*f*t+.6*np.sin(2*np.pi*.07*t+c)
            out[c]+=g*.5*(np.sin(ph)+.35*np.sin(2*ph+.4)+.12*np.sin(3*ph))*(.8+.2*np.sin(2*np.pi*.11*t+c*1.3))
# voci: quattro accordi lenti che si sciolgono uno nell'altro
ac=[(50,57,64,65),(46,53,60,65),(43,55,58,69),(50,57,62,64)]; L=D/len(ac)
for i,a in enumerate(ac):
    e=np.clip(1-np.abs(t-(i+.5)*L)/(L*.95),0,1); e=np.sin(e*np.pi/2)**2
    for j,m in enumerate(a):
        for c in(0,1):
            x=np.zeros(N)
            for k in range(5):
                f=hz(m)*(1+r.uniform(-.0035,.0035)); p=r.uniform(0,6.28)
                for h in range(1,7): x+=np.sin(2*np.pi*f*h*t+p*h+.3*np.sin(2*np.pi*.23*t+k))/h**1.7
            out[c]+=.028*e*x*(.75+.25*np.sin(2*np.pi*(.09+.03*j)*t+c*2))
# vento che passa da un lato all'altro
for f,g,w in((420,.35,.083),(900,.16,.061)):
    n=bp(r.standard_normal(N),f*.7,f*1.4); s=(.5+.5*np.sin(2*np.pi*w*t-1.2))**1.6; p=.5+.4*np.sin(2*np.pi*.05*t)
    out[0]+=g*n*s*(1-p); out[1]+=g*n*s*p
# gocce lontane, poche
for at,m,p in((2.4,81,.3),(6.1,76,.75),(9.7,86,.2),(13.2,77,.6),(16.0,84,.4),(18.6,81,.7)):
    if at<D-2:
        k=int(at*S); u=t[:N-k]; x=.05*np.exp(-u*2.6)*np.sin(2*np.pi*hz(m)*u+1.2*np.exp(-u*9)*np.sin(2*np.pi*hz(m)*2.01*u)); out[0,k:]+=x*(1-p); out[1,k:]+=x*p
# caverna
R=int(S*3.8); q=np.arange(R)/S; w=[]
for c in(0,1):
    ir=lp(r.standard_normal(R),2600)*np.exp(-q*1.5); ir/=np.sqrt((ir**2).sum()); w.append(fftconvolve(out[c],ir)[:N])
o=np.array([lp(out[c]*.62+.42*w[c],6500) for c in(0,1)])
o*=np.clip(t/1.0,0,1)**.7*np.clip((D-t)/2.2,0,1); o=np.tanh(o/np.abs(o).max()*1.5)*.72
with wave.open('/root/neb/musica.wav','wb') as f: f.setnchannels(2);f.setsampwidth(2);f.setframerate(S);f.writeframes((o.T*32767).astype('<i2').tobytes())
