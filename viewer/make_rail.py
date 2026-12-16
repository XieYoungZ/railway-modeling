"""Build embedded mono PCM. Recording credits and reuse rights in recordings/README.md."""
import numpy as np,subprocess,base64,json
from scipy import signal as s
R=24000
x=np.frombuffer(subprocess.check_output(['ffmpeg','-v','error','-i','recordings/480813.mp3','-ar',str(R),'-ac','1','-f','f32le','-']),'<f4').astype(float)
rng=np.random.default_rng(83)
def bp(x,l,h):return s.sosfilt(s.butter(2,[l,h],fs=R,btype='bandpass',output='sos'),x)
def norm(x,rms=.15):return x*min(rms/np.std(x),.94/max(abs(x)))
def encode(x):return base64.b64encode(np.round(32767*x).astype('<i2')).decode()
a=bp(x,82,6500)
e=np.mean(bp(x,850,6500)[:R*50].reshape(-1,120)**2,axis=1)
peaks=s.find_peaks(e,distance=60)[0]
peaks=peaks[(peaks>40)&(peaks<len(e)-40)]
score=e[peaks]/(np.mean([e[peaks-j] for j in range(3,12)],axis=0)+np.median(e))
bright=.6*a+.83*bp(a,1150,6200)
hits=[]
for i in peaks[np.argsort(score)[-6:]]:
 y=bright[i*120-216:i*120+1320].copy()
 y*=np.interp(np.arange(len(y)),[0,150,350,680,1050,1535],[0,1,1,.49,.13,0])
 hits.append(encode(norm(y,.19)))
 print('hit',i*.005)
# Median power spectrum suppresses individual transient timing; random phases give a periodic bed.
f,P=s.welch(a,fs=R,nperseg=4096,average='median')
def bed(duration,curve,rail=True):
 n=int(R*duration);hz=np.fft.rfftfreq(n,1/R)
 mag=np.interp(hz,*zip(*curve))
 if rail:mag*=np.sqrt(np.interp(hz,f,P))
 z=np.fft.irfft(np.fft.rfft(rng.normal(size=n))*mag)
 return encode(norm(z))
roll=bed(3,[(0,0),(35,0),(95,1.5),(350,1),(1250,.64),(4200,.18),(6900,0)])
wind=bed(3.5,[(0,0),(70,0),(170,1),(430,.42),(1200,.18),(3500,.028),(6300,0)],False)
curve=bed(3,[(0,0),(330,0),(650,.24),(885,1),(930,.18),(1550,.32),(1860,1.8),(1900,.3),(3100,.3),(4800,0)],False)
legacy=hits
def energy(x):return np.linalg.norm(bp(x,65,9600)+.56*bp(x,1450,9500))
ref=np.mean([energy(np.frombuffer(base64.b64decode(b),'<i2')/32768) for b in legacy])
def pack(x):
 x=x*min(.965/max(abs(x)),ref/energy(x))
 return base64.b64encode(np.round(x*32767).astype('<i2')).decode()
hits=[]
rng=np.random.default_rng(4935)
t=np.arange(4800)/R
for file,times in [('h.ogg',[2.51,2.98,3.45,5.8]),('v.ogg',[3.07,4.14,5.21,6.28])]:
 x=np.frombuffer(subprocess.check_output(['ffmpeg','-loglevel','error','-i',"recordings/"+file,'-ac','1','-ar',str(R),'-f','f32le','-']),dtype='f').astype(float)
 for u in times:
  i=int(u*R)
  j=i-480+np.argmax(np.convolve(bp(x[i-480:i+480],100,1200)**2,np.ones(72),'same'))
  y=bp(x[j-264:j+1464],72,9100)
  y*=np.interp(np.arange(len(y)),[0,170,620,1080,len(y)-1],[0,1,1,.69,0])
  y/=max(abs(y))
  # Smoothed spectral envelope, independent noise phases, synthetic resonance texture for D.
  f,p=s.welch(y,fs=R,nperseg=384)
  z=np.fft.irfft(np.fft.rfft(rng.normal(size=len(t)))*np.sqrt(np.interp(np.fft.rfftfreq(len(t),1/R),f,p)))
  T=np.maximum(0,t-.006);attack=np.minimum(1,T/.0014)
  def norm(z):return z/max(abs(z))
  body=norm(bp(z,95,490)*np.exp(-T/.019)*attack)
  top=norm(bp(z,1040,8400)*np.exp(-T/.026)*attack)
  resonance=sum(np.sin(2*np.pi*hz*T)*np.exp(-T/tau)*w for hz,tau,w in [(146,.034,.26),(263,.026,.21),(1180,.044,.061),(1860,.040,.053),(2830,.032,.036)])
  tail=(resonance+.18*body+.12*top)*np.minimum(1,T/.005)*np.minimum(1,(.2-t)/.025)
  hits.append(pack(np.pad(y,(0,len(t)-len(y)))+tail))
open('src/railBank.js','w').write('export const bank='+json.dumps(dict(hits=hits,roll=roll,wind=wind,curve=curve))+';\n')
