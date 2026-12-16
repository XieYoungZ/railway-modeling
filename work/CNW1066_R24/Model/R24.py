# Cosmetic pass only, after the R15-R23 assignments and glazing.
def enamel():
 root['livery']='C&NW early service • 1959 sister-unit reference • estimated'
 root['marking_basis']='1081, 1959 / 1068, 1974. No confirmed 1066 delivery photograph.'
 coat(steel,'Chassis • graphite','#2B3935',.59,.13)
 coat(dark,'Running • black','#202828',.69,.12)
 coat(top,'Fittings • cast iron','#46504D',.54,.21)
 coat(rim,'Running • tread','#969C99',.27,.84)
 coat(brass,'Fittings • bronze','#946C38',.365,.67)
 coat(rubber,'Gasket • black','#171E1B',.82,0)
 coat(louver,'Fittings • recessed vent','#755018',.74,.025)
 # No metallic flake on painted metal or tinted glass.
 for mat0,rough in [(green,.337),(yellow,.337),(skin,.337),(roofpaint,.484),(glass,.164)]:
  bs=mat0.node_tree.nodes.get('Principled BSDF')
  bs.inputs['Roughness'].default_value=rough
  bs.inputs['Metallic'].default_value=0
 skin.name='Paint • CNW early service atlas'
 for mat0,keys in [(green,'CabDoors CabHinge Sash EndRails RailCuffs GrabShoes SashLip'),
                   (steel,'Walkway LandingShoes'),(top,'StepBolts RailBolts SashBolts'),
                   (yellow,'DoorLeaves DoorPins Handles'),(dark,'StepGrate'),
                   (rim,'PistonRods_A PistonRods_B')]:
  for k in keys.split():bpy.data.objects[k].data.materials[0]=mat0
 for o in made:
  if o.name.startswith('Sill_'):o.data.materials[0]=steel
 # A-end forward designator. Both sides read left to right as seen from outside.
 o=bpy.data.objects['SillPad'];me=o.data
 o.data.materials[0]=skin
 uv=me.uv_layers.active.data
 for face in me.polygons:
  c=face.center
  sign=1 if c.y<0 else -1
  for j in face.loop_indices:
   x,y,z=me.vertices[me.loops[j].vertex_index].co
   u,v=2995,742
   if c.x>6.25 and face.normal.y*sign<-.99:
    u=3120+sign*(x-6.364)*2048
    v=850-(z-1.408)*2048
   uv[j].uv=(u/4096,1-(v+(0 if sign==1 else 1024))/2048)
enamel()
