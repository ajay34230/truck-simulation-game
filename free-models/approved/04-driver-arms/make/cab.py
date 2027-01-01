import bpy,sys,math,os
mode,out=sys.argv[1:3]
bpy.ops.wm.read_factory_settings(use_empty=True); bpy.ops.import_scene.gltf(filepath='/mnt/project-files/truck-game/free-assets/grab3d/truck-cabin-interior.glb')
for i in bpy.data.images:
    if i.size[0]>2048: i.scale(1024 if 'normal' not in i.name else 2048,1024 if 'normal' not in i.name else 2048)
if mode=='new':
    for m in bpy.data.materials:
        if not m.name.endswith('_pbr') or not m.use_nodes: continue
        n=m.node_tree; b=next(x for x in n.nodes if x.type=='BSDF_PRINCIPLED'); L=n.links
        src=b.inputs['Base Color'].links[0].from_socket
        h=n.nodes.new('ShaderNodeSeparateColor'); h.mode='HSV'; L.new(src,h.inputs[0])
        # painted (strong colour) areas become worn dark bronze trim, the rest warm charcoal
        sat=n.nodes.new('ShaderNodeMapRange'); sat.inputs[1].default_value=.32; sat.inputs[2].default_value=.45; L.new(h.outputs[1],sat.inputs[0])
        v=n.nodes.new('ShaderNodeValToRGB'); e=v.color_ramp.elements; e[0].color=(.006,.006,.0065,1); e[1].color=(.42,.40,.37,1); e[1].position=1
        k=v.color_ramp.elements.new(.45); k.color=(.05,.048,.046,1); k=v.color_ramp.elements.new(.75); k.color=(.17,.16,.15,1); L.new(h.outputs[2],v.inputs[0])
        t=n.nodes.new('ShaderNodeValToRGB'); e=t.color_ramp.elements; e[0].color=(.035,.02,.012,1); e[1].color=(.2,.115,.06,1); L.new(h.outputs[2],t.inputs[0])
        mx=n.nodes.new('ShaderNodeMix'); mx.data_type='RGBA'; L.new(sat.outputs[0],mx.inputs[0]); L.new(v.outputs[0],mx.inputs[6]); L.new(t.outputs[0],mx.inputs[7])
        co=n.nodes.new('ShaderNodeTexCoord'); g=n.nodes.new('ShaderNodeTexVoronoi'); g.feature='DISTANCE_TO_EDGE'; g.inputs['Scale'].default_value=260; L.new(co.outputs['Object'],g.inputs['Vector'])
        d=n.nodes.new('ShaderNodeTexNoise'); d.inputs['Scale'].default_value=7; d.inputs['Detail'].default_value=8; L.new(co.outputs['Object'],d.inputs['Vector'])
        dr=n.nodes.new('ShaderNodeMapRange'); dr.inputs[1].default_value=.35; dr.inputs[2].default_value=.75; dr.inputs[3].default_value=.42; dr.inputs[4].default_value=.68; L.new(d.outputs[0],dr.inputs[0])
        dm=n.nodes.new('ShaderNodeMix'); dm.data_type='RGBA'; dm.blend_type='MULTIPLY'; dm.inputs[0].default_value=.35; L.new(mx.outputs[2],dm.inputs[6]); L.new(d.outputs[0],dm.inputs[7])
        L.new(dm.outputs[2],b.inputs['Base Color']); L.new(dr.outputs[0],b.inputs['Roughness'])
        bp=n.nodes.new('ShaderNodeBump'); bp.inputs['Strength'].default_value=.18; bp.inputs['Distance'].default_value=.0006; L.new(g.outputs[0],bp.inputs['Height'])
        nl=b.inputs['Normal'].links
        if nl: L.new(nl[0].from_socket,bp.inputs['Normal'])
        L.new(bp.outputs[0],b.inputs['Normal'])
from mathutils import Vector
cam=bpy.data.objects.new('c',bpy.data.cameras.new('c')); bpy.context.collection.objects.link(cam); cam.data.lens=19; cam.data.clip_start=.02
cam.location=(.45,.62,1.22); d=Vector((.18,-1.2,.86))-cam.location; cam.rotation_euler=d.to_track_quat('-Z','Y').to_euler()
s=bpy.context.scene; s.camera=cam; w=s.world=bpy.data.worlds.new('w'); w.use_nodes=True; e=w.node_tree.nodes.new('ShaderNodeTexEnvironment'); e.image=bpy.data.images.load(sys.argv[3]); w.node_tree.links.new(e.outputs[0],w.node_tree.nodes['Background'].inputs[0])
mp=w.node_tree.nodes.new('ShaderNodeMapping'); tc=w.node_tree.nodes.new('ShaderNodeTexCoord'); mp.inputs['Rotation'].default_value=(0,0,math.radians(float(sys.argv[4]))); w.node_tree.links.new(tc.outputs['Generated'],mp.inputs[0]); w.node_tree.links.new(mp.outputs[0],e.inputs[0])
s.render.engine='CYCLES'; s.cycles.samples=20; s.cycles.use_denoising=True; s.render.resolution_x=960; s.render.resolution_y=540; s.render.filepath=os.path.abspath(out); s.view_settings.view_transform='AgX'; s.view_settings.exposure=.9
bpy.ops.render.render(write_still=True)
