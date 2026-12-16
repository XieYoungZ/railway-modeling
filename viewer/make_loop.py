import base64,subprocess,numpy as np
x=np.frombuffer(subprocess.check_output(['node','reed.cjs']),'<f4')
f=np.fft.rfftfreq(len(x),1/24000)
db=np.interp(f,[0,95,155,311,466,622,780,1000,1450,1900,2500,3600,10000],[0,3,8,9,5,0,-1,2,3,3,1,0,0])
z=np.fft.irfft(np.fft.rfft(x)*10**(db/20))
scale=32760/max(abs(z))
open('src/power.js','w').write('export const scale='+str(float(scale))+", pcm='"+base64.b64encode(np.rint(z*scale).astype('<i2')).decode()+"';\n")
