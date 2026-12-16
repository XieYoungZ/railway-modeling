import wave,numpy as np,sys
for path in sys.argv[1:]:
 a=np.frombuffer(wave.open(path).readframes(44100*16),'<i2')[::2]/32768
 print(path,'peak',20*np.log10(abs(a).max()))
 for t in [.3,2.05,5.1,8.6,10.3,12.3]:
  x=a[int(44100*t):int(44100*t)+35280];print(t,round(float(20*np.log10(np.std(x))),2))
