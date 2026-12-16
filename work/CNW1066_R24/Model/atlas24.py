"""C&NW early-service study. Atlas coordinates match paint.py, dimensions in m."""
from pathlib import Path
import subprocess,json,os
from fontTools.ttLib import TTFont
from fontTools.pens.svgPathPen import SVGPathPen
from fontTools.pens.boundsPen import BoundsPen
P=Path(__file__).resolve().parent
palette=dict(yellow='#F0B52B',green='#123F32',letter='#F9CD62',ivory='#FFF2CF',
             plate='#132320',shadow='#09291F',frame='#2B3935')
(P/'palette24.json').write_text(json.dumps(palette,indent=2)+'\n')
Y,G,L,I,K,S,F=palette.values()
s=['<svg xmlns="http://www.w3.org/2000/svg" width="4096" height="2048">']
def rect(x,y,w,h,c):
 s.append(f'<rect x="{x}" y="{y}" width="{w}" height="{h}" fill="{c}"/>')
font=TTFont(subprocess.check_output(['fc-match','-f','%{file}','Liberation Serif:style=Bold'],text=True))
glyphs=font.getGlyphSet()
def lettering(x,y,w,h,label,tracking,color):
 # Centre by visible glyph extents rather than by the font advance.
 shapes=[]
 for letter in label:
  g=glyphs[font.getBestCmap()[ord(letter)]]
  pen=SVGPathPen(glyphs);g.draw(pen)
  bounds=BoundsPen(glyphs);g.draw(bounds)
  shapes.append((pen.getCommands(),bounds.bounds))
 lo=min(bb[1] for _,bb in shapes);hi=max(bb[3] for _,bb in shapes)
 scale=(w-(len(label)-1)*tracking)/sum(bb[2]-bb[0] for _,bb in shapes)
 left=x-w/2
 for path,(x0,y0,x1,y1) in shapes:
  s.append(f'<path transform="translate({left} {y+h/2}) scale({scale} {-h/(hi-lo)}) translate({-x0} {-lo})" d="{path}" fill="{color}"/>')
  left+=(x1-x0)*scale+tracking
rect(0,0,4096,2048,Y)
for i,sign in enumerate((1,-1)):
 off=1024*i
 def X(x):return 1638+sign*x*219
 def Z(z):return off+980-z*219
 # The two cab sides read independently, with clearance for the water fittings.
 rect(0,off,3276,Z(3.338)-off,G)
 x=X(-3.735)
 rect(x-204,off,408,700,G)
 lettering(x,Z(2.359),234,45,'CNW',12,L)
 lettering(x,Z(1.804),209,63,'1066',7,L)
 # Reserved space below the mapped hood, for the F stencil on both side sills.
 rect(2970,off+700,300,295,F)
 lettering(3120,off+850,101,139,'F',0,I)
 # One broad V on the upper face and a second pair of lower arms.
 rect(3300,off,796,1315-3.338*360,G)
 for z in (2.165,1.327):
  v=off+1315-z*360
  s.append(f'<path d="M3310 {v-361} L3698 {v} L4086 {v-361}" stroke="{G}" fill="none" stroke-width="125" stroke-linejoin="miter"/>')
 # Four boards, common face projection. Keep the border inside the lit area.
 rect(3300,off+787,796,237,K)
 rect(3366,off+816,664,181,L)
 rect(3370,off+820,656,173,K)
 lettering(3698,off+906,521,137,'1066',16,I)
s.append('</svg>')
path=P/'CNW1066_R24_Atlas.svg'
path.write_text('\n'.join(s)+'\n')
subprocess.run(['inkscape',str(path),'--export-filename='+str(path.with_suffix('.png'))],check=True)
