from pathlib import Path
import subprocess,json
P=Path(__file__).resolve().parent
palette=dict(yellow='#F4B622',green='#104735',red='#B62A20',black='#11191A',ivory='#FFF7DB')
(P/'palette.json').write_text(json.dumps(palette,indent=2))
Y,G,R,K,I=palette.values()
s=['<svg xmlns="http://www.w3.org/2000/svg" width="4096" height="2048">']
def rect(x,y,w,h,c):s.append(f'<rect x="{x}" y="{y}" width="{w}" height="{h}" fill="{c}"/>')
def text(x,y,size,label,col,scale=1,font='Liberation Sans'):
 s.append(f'<text transform="translate({x} {y}) scale({scale} 1)" font-family="{font}" font-weight="bold" font-size="{size}" text-anchor="middle" fill="{col}">{label}</text>')
def ball(x,y):
 s.append(f'<g transform="translate({x} {y}) scale(.96)">')
 for r,c in [(96,K),(93,I),(89,R)]:s.append(f'<circle r="{r}" fill="{c}"/>')
 rect(-129,-25,258,50,K);rect(-126,-22,252,44,I);rect(-123,-19,246,38,K)
 text(0,-35,24,'CHICAGO',I,.95);text(0,-63,17,'★',I,1,'DejaVu Sans')
 text(0,11,30,'NORTH WESTERN',I,.88,'Nimbus Sans Narrow')
 text(0,51,24,'SYSTEM',I,.98)
 text(0,74,17,'★',I,1,'DejaVu Sans')
 s.append('</g>')
rect(0,0,4096,2048,Y)
# Side A running right, then opposite side. Both read upright.
for i,sign in enumerate([1,-1]):
 off=1024*i
 def X(x):return 1638+sign*x*219
 def Z(z):return off+980-z*219
 rect(0,off,3276,980-3.226*219,G)
 lo=min(X(-4.665),X(-2.805))
 rect(lo,Z(3.65),1.86*219,175,Y)
 rect(lo,off,1.86*219,980-3.636*219,G)
 ball(X(-3.735),Z(2.074))
 pitch=7.66/14
 for j,digit in enumerate('1066'):
  center=-2.7+(5.5+(j if sign>0 else 3-j))*pitch
  text(X(center),Z(2.578),98,digit,G,1.19)
 # End cap projection, 1 metre = 360 pixels. Double V on both ends.
 rect(3300,off,796,1315-3.226*360,G)
 for z,w in [(2.765,55),(2.51,24)]:
  y=off+1315-z*360
  s.append(f'<path d="M3310 {y-162} L3698 {y} L4086 {y-162}" stroke="{G}" fill="none" stroke-width="{w}"/>')
 rect(3300,off+787,796,237,K)
 text(3698,off+980,218,'1066',I,1.12)
s.append('</svg>')
(P/'CNW1066_Atlas.svg').write_text('\n'.join(s))
subprocess.run(['inkscape',str(P/'CNW1066_Atlas.svg'),'--export-filename='+str(P/'CNW1066_Atlas.png')],check=True)
