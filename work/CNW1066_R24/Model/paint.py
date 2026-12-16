# Project meters in Blender world space to UV0. Both sides have independent artwork.
palette=json.loads((P/('palette24.json' if rev>=24 else 'palette.json')).read_text())
def rgb(col):
 c=bytes.fromhex(palette.get(col,col).lstrip('#'))
 return tuple(v/3294.6 if v<=10 else ((v/255+.055)/1.055)**2.4 for v in c)
def coat(m,name,col,rough=.42,metal=.09):
 m.name=name;m.diffuse_color=(*rgb(col),1)
 bs=m.node_tree.nodes.get('Principled BSDF')
 for k,v in [('Base Color',m.diffuse_color),('Metallic',metal),('Roughness',rough)]:bs.inputs[k].default_value=v
 return m
def material(name,col,*args):return coat(mat(name,rgb(col)),name,col,*args)
coat(steel,'Chassis • graphite','#303636',.58,.34)
coat(dark,'Running • black','#1D2223',.61,.28)
coat(top,'Fittings • cast iron','#414645',.49,.36)
coat(rim,'Running • tread','#878C89',.315,.72)
coat(glass,'Glass • smoke blue','#203844',.16,.32)
coat(skin,'Paint • CNW 1953 atlas','yellow',.385)
green=material('Paint • Candy Apple Green','green')
yellow=material('Paint • Stagecoach Yellow','yellow')
roofpaint=material('Roof • deep green','green',.51)
rubber=material('Gasket • black','#151915',.72,0)
brass=material('Fittings • bronze','#926329',.39,.49)
louver=material('Fittings • recessed vent','#654410',.68,.1)
lampB=material('LampB • lens','#FFF1C1',.21,.14)
coat(lens,'LampA • lens','#FFF1C1',.21,.14)
atlas='CNW1066_R24_Atlas.png' if rev>=24 else 'CNW1066_Atlas.png'
img=bpy.data.images.load(str(P/atlas));img.colorspace_settings.name='sRGB';img.pack();img.filepath='//'+atlas
tree=skin.node_tree;tex=tree.nodes.new('ShaderNodeTexImage');tex.image=img;tex.location=(-440,240)
tree.links.new(tex.outputs['Color'],tree.nodes.get('Principled BSDF').inputs['Base Color'])
root['livery']='C&NW 1953 • System study';root['atlas_size']='4096x2048 sRGB'
for o in made:
 name=o.name
 if name in ('Cab','Doors','Hood_A','Hood_B','BoardGlass'):
  o.data.materials[0]=skin;me=o.data
  uv=me.uv_layers.active.data
  for face in me.polygons:
   c=face.center
   sign=1 if c.y<0 else -1
   end=1 if c.x>0 else -1
   for j in face.loop_indices:
    x,y,z=me.vertices[me.loops[j].vertex_index].co
    u=1638+sign*x*219;v=(0 if sign==1 else 1024)+980-z*219
    if name=='BoardGlass':
     u=3698+end*(y-(.503 if c.y>0 else -.503))*1750
     v=(0 if end==1 else 1024)+906-(z-3.244)*970
    elif name.startswith('Hood') and abs(face.normal.x)>.38 and abs(c.x)>6.4:
     u=3698+end*y*360;v=(0 if end==1 else 1024)+max(16,min(754,1315-z*360))
    elif name=='Cab' and abs(face.normal.y)<.7:
     u=1638-3.735*219+184+y*4
    elif name.startswith('Hood') and abs(face.normal.y)<.7:
     u=1638+sign*x*219;v=(0 if sign==1 else 1024)+min(215,980-z*219)
    uv[j].uv=(u/4096,1-v/2048)
  continue
 if name.startswith('Sill_'):o.data.materials[0]=yellow
 for m,keys in [(green,'SideRails Stanchions Feet CabTrim Handles RadFrame Headlights Boards StackBase Horn'),(roofpaint,'Roof_Cab TopGrille Hatches Hinges'),(yellow,'CabDoors Blades Sash RadFins Edges GrabIrons EndRails'),(rubber,'Rubber'),(louver,'Louvers'),(lampB,'LampB'),(rim,'Bezel')]:
  if name in keys.split():o.data.materials[0]=m
 if name.startswith('Fuel_port_'):o.data.materials[0]=brass
 if name in ['LampA','LampB']:o['lamp_end']=name[-1]
