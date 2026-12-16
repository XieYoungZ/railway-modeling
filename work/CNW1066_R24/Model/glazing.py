# Per-pane vertical tint, exported to COLOR_0. No transparent sorting over a solid cab.
def tint_panes():
 me=bpy.data.objects['Glass'].data
 layer=me.color_attributes.new(name='Tint',type='FLOAT_COLOR',domain='POINT')
 for v in me.vertices:
  x,y,z=v.co
  u=(z-3.8)/.33 if z>3.7 else (z-2.67)/.90
  if rev>=21 and abs(y)>1.46:u=(z-2.67-sill_delta)/(.90-sill_delta)
  u=max(0,min(1,u))
  edge=.82 if abs(y)>1.48 and x<cx else 1
  layer.data[v.index].color=((.009+.067*u)*edge,(.024+.128*u)*edge,(.032+.156*u)*edge,1)
 tree=glass.node_tree
 attr=tree.nodes.new('ShaderNodeVertexColor');attr.layer_name='Tint';attr.location=(-450,110)
 bs=tree.nodes.get('Principled BSDF')
 bs.inputs['Roughness'].default_value=.14
 bs.inputs['Metallic'].default_value=.12
 tree.links.new(attr.outputs['Color'],bs.inputs['Base Color'])
tint_panes()
