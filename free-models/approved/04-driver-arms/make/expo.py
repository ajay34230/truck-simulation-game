# puts the poses of every driving action into the arm files as animations (one still pose each) and checks them by loading again
import bpy,json,glob,os,sys
from mathutils import Matrix
side=sys.argv[1]; bpy.ops.wm.read_factory_settings(use_empty=True); bpy.ops.import_scene.gltf(filepath=os.path.abspath(f'sl/arm_{side}.glb'))
a=next(o for o in bpy.data.objects if o.type=='ARMATURE'); keep=[o for o in bpy.data.objects if 'cosphere' not in o.name]
for b in a.pose.bones: b.rotation_mode='QUATERNION'
a.animation_data_create(); N={}
for f in sorted(glob.glob('po/*.json')):
    d=json.load(open(f))[side]['pose']; nm=os.path.basename(f)[:-5]; A=bpy.data.actions.new(nm); A.use_fake_user=True; a.animation_data.action=A
    for b in a.pose.bones:
        b.matrix_basis=Matrix(d[b.name])
        for p in('location','rotation_quaternion'): b.keyframe_insert(p,frame=1); b.keyframe_insert(p,frame=2)
    bpy.context.view_layer.update(); N[nm]={b.name:b.matrix.copy() for b in a.pose.bones}
bpy.ops.object.select_all(action='DESELECT')
for o in keep: o.select_set(True)
out=os.path.abspath(f'sl/arm_{side}_driving.glb')
bpy.ops.export_scene.gltf(filepath=out,use_selection=True,export_animations=True,export_animation_mode='ACTIONS',export_image_format='JPEG',export_jpeg_quality=88)
bpy.ops.wm.read_factory_settings(use_empty=True); bpy.ops.import_scene.gltf(filepath=out); a=next(o for o in bpy.data.objects if o.type=='ARMATURE'); w=0; got=[]
for A in bpy.data.actions:
    k=next((n for n in N if A.name.startswith(n)),None)
    if not k: continue
    a.animation_data.action=A
    if A.slots: a.animation_data.action_slot=A.slots[0]
    bpy.context.scene.frame_set(1); got.append(k); w=max([w]+[(a.pose.bones[n].matrix.translation-m.translation).length for n,m in N[k].items()])
print('CHECK',side,len(got),'poses, largest joint error mm',round(w*1000,3),os.path.getsize(out)//1000,'kB')
