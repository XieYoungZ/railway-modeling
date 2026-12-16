import bpy,os
from pathlib import Path
P=Path(__file__).resolve().parent
exec((P/'Model/views.py').read_text().split("view('side'")[0])
P=P/'QA'
rev=bpy.data.objects['CNW1066']['revision']
sc.render.film_transparent=False
sc.cycles.use_denoising=False
sc.cycles.max_bounces=2
# Matching orthographic views. Same seed, lens, lighting and exposure in both files.
for k,vec,span,target in [
 ('cab',(0,-1,0),3.68,(-3.735,-1.48,2.684)),
 ('nose',(1,0,0),3.60,(6.81,0,2.327)),
 ('hood',(2,-10,1.7),6.65,(2.363,-.81,2.32)),
 ('back',(-7,8,2.9),5.19,(-5.646,.38,2.36)),
 ('frame',(2,-10,2),4.97,(4.66,-.96,1.63))]:
 if k in os.environ.get('SHOTS','cab nose hood back frame').split():
  view(rev+'_'+k,vec,span,1056,880,target,7)
if rev=='R24' and 'SHOTS' not in os.environ:
 view('R24_whole',(8,-10,3.55),16.15,1650,850,(-.076,0,1.84),7)
 view('R24_side',(0,-1,0),18.2,2048,580,(-.076,0,2.16),8)
