import numpy as np
from scipy.io import wavfile
parts=[]
for ver in ['a','b']:
 r,x=wavfile.read('GG1_Joints_083'+ver+'.wav')
 assert r==44100
 y=x[8*r:16*r].astype(float)
 y[:441]*=np.linspace(0,1,441)[:,None]
 y[-441:]*=np.linspace(1,0,441)[:,None]
 print(ver,'peak',np.max(abs(y))/32768)
 parts.append(y)
wavfile.write('GG1_Joints_AB_083b.wav',r,np.round(np.concatenate(parts)*5).clip(-32767,32767).astype('<i2'))
