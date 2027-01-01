# joins the sleeve to the hand (right or left), adds wrist, elbow and shoulder bones, saves a GLB
import bpy,pickle,sys,math,numpy as np,os
from mathutils import Vector
X='/home/claude/godotvr/godot-xr-tools/addons/godot-xr-tools/hands/'
side=sys.argv[1]; out=sys.argv[2]; SK=sys.argv[3] if len(sys.argv)>3 else 'african_realistic_baseColor.png'; Z=side.upper(); mir=-1 if side=='l' else 1
bpy.ops.wm.read_factory_settings(use_empty=True); bpy.ops.import_scene.gltf(filepath=X+f'model/hand_{side}.gltf')
for o in list(bpy.data.objects):
    if 'cosphere' in o.name: bpy.data.objects.remove(o)
hand=[o for o in bpy.data.objects if o.type=='MESH'][0]; a=[o for o in bpy.data.objects if o.type=='ARMATURE'][0]
for b in a.pose.bones: b.custom_shape=None
S0,S1=.235,.335; ANG=math.radians(65); OFF=-.040
def line(s):
    n=200; y=z=0; d=s/n
    for i in range(n): q=(i+.5)*d; g=ANG*np.clip((q-S0)/(S1-S0),0,1); y-=math.cos(g)*d; z+=math.sin(g)*d
    return y+OFF,z
W=Vector((-.002*mir,-.012,.001)); sm=(S0+S1)/2
ey,ez=line(S0); d=(S1-S0)/2; EL=Vector((0,ey-d,ez)); sy,sz=line(.60); SH=Vector((0,sy,sz))
bpy.context.view_layer.objects.active=a; bpy.ops.object.mode_set(mode='EDIT'); eb=a.data.edit_bones; M=a.matrix_world.inverted()
def bone(n,h,t,p): b=eb.new(n); b.head=M@h; b.tail=M@t; b.parent=eb[p]; b.use_connect=False; b.align_roll(Vector((1,0,0))); return b
bone(f'Forearm_{Z}',W,EL,f'Wrist_{Z}'); bone(f'UpperArm_{Z}',EL,SH,f'Forearm_{Z}'); bpy.ops.object.mode_set(mode='OBJECT')
P=pickle.load(open('sl/low.pkl','rb')); V=[(x*mir,y,z) for x,y,z in P['V']]; F=[f if mir>0 else f[::-1] for f in P['F']]; U=[u if mir>0 else u[::-1] for u in P['U']]
m=bpy.data.meshes.new(f'Sleeve_{Z}'); m.from_pydata(V,[],F); m.update(); m.polygons.foreach_set('use_smooth',[True]*len(F)); l=m.uv_layers.new(name='UVMap')
for p,q in zip(m.polygons,U):
    for li,c in zip(p.loop_indices,q): l.data[li].uv=c
s=bpy.data.objects.new(f'Sleeve_{Z}',m); bpy.context.collection.objects.link(s); s.parent=a; s.matrix_world=__import__('mathutils').Matrix.Identity(4); mo=s.modifiers.new('Armature','ARMATURE'); mo.object=a
gf=s.vertex_groups.new(name=f'Forearm_{Z}'); gu=s.vertex_groups.new(name=f'UpperArm_{Z}'); h=ANG/2; ax=Vector((0,-math.cos(h),math.sin(h)))
for i,(v,p) in enumerate(zip(V,P['part'])):
    t=(Vector(v)-EL).dot(ax); w=0 if p else float(np.clip(t/.11+.5,0,1)); w=w*w*(3-2*w)
    if w<1: gf.add([i],1-w,'REPLACE')
    if w>0: gu.add([i],w,'REPLACE')
def mat(n,bc,orm,nr,rs=None):
    k=bpy.data.materials.new(n); k.use_nodes=True; N=k.node_tree.nodes; K=k.node_tree.links; b=N['Principled BSDF']
    def im(f,nc): x=N.new('ShaderNodeTexImage'); x.image=bpy.data.images.load(os.path.abspath(f)); x.image.colorspace_settings.name='Non-Color' if nc else 'sRGB'; return x
    K.new(im(bc,0).outputs[0],b.inputs['Base Color']); nm=N.new('ShaderNodeNormalMap'); nm.inputs[0].default_value=rs or 1; K.new(im(nr,1).outputs[0],nm.inputs[1]); K.new(nm.outputs[0],b.inputs['Normal'])
    o=im(orm,1); sp=N.new('ShaderNodeSeparateColor'); K.new(o.outputs[0],sp.inputs[0]); K.new(sp.outputs[1],b.inputs['Roughness']); K.new(sp.outputs[2],b.inputs['Metallic']); return k
T=X+'textures/'; hand.data.materials.clear(); hand.data.materials.append(mat('skin',T+SK,T+'hands_occlusionRoughnessMetallic.png',T+'hands_normal.png',.6)); s.data.materials.append(mat('sleeve_cloth','sl/sleeve_khaki_basecolor.png','sl/sleeve_occlusionRoughnessMetallic.png','sl/sleeve_normal.png'))
hand.name=hand.data.name=f'Hand_{Z}'; a.name=f'Arm_{Z}'
n=len(a.data.bones); print('INFO',side,n,'bones',[sum(len(p.vertices)-2 for p in o.data.polygons) for o in(hand,s)],'elbow',EL[:],'shoulder',SH[:])
bpy.ops.export_scene.gltf(filepath=os.path.abspath(out),export_format='GLB',export_image_format='AUTO',export_animations=False)
