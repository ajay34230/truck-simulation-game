# contact sheet of GLB files: python3 rn.py out.jpg cell cols yaw file...   (yaw 0 = front/side view)
import bpy,sys,math,os,numpy as np
from mathutils import Vector,Matrix
out,cell,cols,yaw=sys.argv[1],int(sys.argv[2]),int(sys.argv[3]),float(sys.argv[4]); F=sys.argv[5:]
bpy.ops.wm.read_factory_settings(use_empty=True); s=bpy.context.scene; rows=-(-len(F)//cols)
for i,f in enumerate(F):
    f,_,y=f.partition('@'); old=set(bpy.data.objects); bpy.ops.import_scene.gltf(filepath=os.path.abspath(f)); new=[o for o in bpy.data.objects if o not in old]
    for o in new:
        if 'cosphere' in o.name: bpy.data.objects.remove(o)
    new=[o for o in bpy.data.objects if o not in old]; bpy.context.view_layer.update()
    V=np.array([o.matrix_world@Vector(c) for o in new if o.type=='MESH' for c in o.bound_box]); c=(V.min(0)+V.max(0))/2; r=np.linalg.norm(V.max(0)-V.min(0))/2
    M=Matrix.Translation((i%cols*2.05,0,-(i//cols)*2.05))@Matrix.Rotation(math.radians(float(os.environ.get('PITCH','20'))),4,'X')@Matrix.Rotation(math.radians(float(y) if y else yaw),4,'Z')@Matrix.Scale(float(os.environ.get('ZOOM','1.12'))/r,4)@Matrix.Translation(-Vector(c))
    for o in new:
        if o.type=='MESH' and o.name.startswith(('leaves','far')): o.visible_shadow=False; o.visible_diffuse=False
    if os.environ.get('SPIN'):
        for o in new:
            if o.name.startswith(('wheel_','axle_')): o.matrix_world=o.matrix_world@Matrix.Rotation(math.radians(float(os.environ['SPIN'])),4,'X')
        bpy.context.view_layer.update()
    for o in new:
        if o.parent is None: o.matrix_world=M@o.matrix_world
cam=bpy.data.objects.new('c',bpy.data.cameras.new('c')); s.collection.objects.link(cam); s.camera=cam; cam.data.type='ORTHO'; cam.data.ortho_scale=2.05*max(cols,rows); cam.location=((cols-1)*1.025,-20,-(rows-1)*1.025); cam.rotation_euler=(math.pi/2,0,0); cam.data.clip_end=60
w=s.world=bpy.data.worlds.new('w'); w.use_nodes=True; w.node_tree.nodes['Background'].inputs[0].default_value=(.75,.8,.88,1); w.node_tree.nodes['Background'].inputs[1].default_value=.75
l=bpy.data.objects.new('l',bpy.data.lights.new('l','SUN')); l.data.energy=3; l.data.angle=.05; l.rotation_euler=(math.radians(48),math.radians(-10),math.radians(-35)); s.collection.objects.link(l)
s.render.engine='CYCLES'; s.cycles.samples=int(os.environ.get('SMP','8')); s.cycles.use_denoising=True; s.cycles.max_bounces=3; s.render.resolution_x=cols*cell; s.render.resolution_y=rows*cell; s.view_settings.view_transform='AgX'; s.view_settings.exposure=.4; s.render.image_settings.file_format='JPEG'; s.render.filepath=os.path.abspath(out); bpy.ops.render.render(write_still=True)
