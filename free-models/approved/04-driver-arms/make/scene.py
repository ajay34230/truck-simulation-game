# driver's view test: arms on the wheel or right hand on the gear lever, in the open cabin we hold (dark trial paint)
import bpy,sys,math,os,numpy as np
from mathutils import Vector,Matrix,Euler
mode,out,W,H,SMP=sys.argv[1],sys.argv[2],int(sys.argv[3]),int(sys.argv[4]),int(sys.argv[5])
src=open('cab.py').read().split("from mathutils import Vector")[0].replace("mode,out=sys.argv[1:3]","mode_='new'").replace("if mode=='new'","if True"); exec(src)
X='/home/claude/godotvr/godot-xr-tools/addons/godot-xr-tools/hands/'
wheel=next(o for o in bpy.data.objects if 'steering_wheel' in o.name and o.type=='MESH')
P=np.array([wheel.matrix_world@v.co for v in wheel.data.vertices]); 
# rim circle: farthest points from the hub
c=(P.min(0)+P.max(0))/2; u,s_,vt=np.linalg.svd(P-P.mean(0),full_matrices=False); n=Vector(vt[2]); 
if n.y<0: n=-n   # towards the driver
q=P-c; rad=np.linalg.norm(q-np.outer(q@np.array(n),np.array(n)),axis=1); R=np.percentile(rad,99.5); rim=P[rad>R*.93]; off=((rim-c)@np.array(n)).mean(); C=Vector(c)+n*off; R=R-.014
right=Vector((-1,0,0)); up=n.cross(right).normalized(); up=up if up.z>0 else -up
print('INFO wheel',C[:],R,n[:],up[:])
def load(side):
    old=set(bpy.data.objects); bpy.ops.import_scene.gltf(filepath=os.path.abspath(f'sl/arm_{side}.glb')); new=[o for o in bpy.data.objects if o not in old]
    for o in new:
        if 'cosphere' in o.name: o.hide_render=True
    return next(o for o in new if o.type=='ARMATURE')
def one(a,side,act):
    with bpy.data.libraries.load(X+f'blend/animations/animations_hand_{side}.blend') as (f,t): t.actions=[act]
    A=t.actions[0]; a.animation_data_create(); a.animation_data.action=A; a.animation_data.action_slot=A.slots[0]; bpy.context.scene.frame_set(1); bpy.context.view_layer.update()
    M={b.name:b.matrix_basis.copy() for b in a.pose.bones}; a.animation_data_clear(); return M
def pose(a,side,act,act2=None,amt=0,thumb=None):
    M=one(a,side,act); M2=one(a,side,act2) if act2 else M
    for b in a.pose.bones:
        if b.name.startswith(('Wrist','Fore','Upper')): b.matrix_basis=Matrix.Identity(4); continue
        k=(thumb if thumb is not None and b.name.startswith('Thumb') else amt); k=k[b.name.split('_')[0]] if isinstance(k,dict) else k
        l,q,s_=M[b.name].decompose(); l2,q2,_=M2[b.name].decompose(); b.matrix_basis=Matrix.Translation(l.lerp(l2,k))@q.slerp(q2,k).to_matrix().to_4x4()
def curl(a,side,base,shut,k,th):   # k: per finger how far from the open to the shut hand, above 1 closes further
    A=one(a,side,base); B=one(a,side,shut)
    for b in a.pose.bones:
        if b.name.startswith(('Wrist','Fore','Upper')): b.matrix_basis=Matrix.Identity(4); continue
        f=b.name.split('_')[0]; w=th if f=='Thumb' else (k.get(f,k.get('*',1)) if isinstance(k,dict) else k)
        l,q,_=A[b.name].decompose(); l2,q2,_=B[b.name].decompose(); d=q.inverted()@q2
        if d.w<0: d=-d
        ax,an=d.to_axis_angle(); from mathutils import Quaternion as Q; b.matrix_basis=Matrix.Translation(l.lerp(l2,min(w,1)))@(q@Q(ax,an*w)).to_matrix().to_4x4()
def place(a,side,X_,Y_,anchor,at):   # hand axes: X_ back of hand (right hand), Y_ along the fingers; anchor point in hand space goes to 'at'
    Y_=Y_.normalized(); X_=(X_-Y_*X_.dot(Y_)).normalized(); Z_=X_.cross(Y_)
    m=Matrix((X_,Y_,Z_)).transposed().to_4x4(); m.translation=at-m.to_3x3()@anchor; a.matrix_world=m@a.matrix_world.copy() if False else m@REST[a.name]
REST={}
def ik(a,Z,sh):   # aim forearm and upper arm at the shoulder
    bpy.context.view_layer.update(); f=a.pose.bones[f'Forearm_{Z}']; u=a.pose.bones[f'UpperArm_{Z}']; mw=a.matrix_world
    w=mw@f.head; l1=(f.bone.length); l2=(u.bone.length); d=sh-w; D=min(d.length,(l1+l2)*.985); dr=d.normalized(); A=(l1*l1-l2*l2+D*D)/(2*D); h=math.sqrt(max(l1*l1-A*A,0)); side=Vector((-EO[Z] if Z=='R' else EO[Z],.1,-1)); side=(side-dr*side.dot(dr)).normalized(); el=w+dr*A+side*h; sh2=w+dr*D
    def aim(b,h0,t0,roll):
        # keep the bone's plane of bending (its inner side faces the shoulder side)
        y=(t0-h0).normalized(); r=(mw@b.bone.matrix_local).to_3x3(); return y,r
    for b,h0,t0 in((f,w,el),(u,el,sh2)):
        y=(t0-h0).normalized(); pl=(sh2-w).cross(el-w).normalized()   # plane normal
        rest=(mw@b.bone.matrix_local).to_3x3(); xr=pl*(1 if Z=='R' else 1)
        # rest: plane normal is the hand's X axis
        hx=(mw.to_3x3()@Vector((1,0,0))).normalized(); rl=rest.inverted()@hx; yb=Vector((0,1,0)); rl=(rl-yb*rl.y).normalized(); zb=rl.cross(yb)
        tw=pl if pl.dot(hx)>0 or True else -pl; 
        if TW[Z]<0: tw=-tw
        tz=tw.cross(y); m=Matrix((tw,y,tz)).transposed()@Matrix((rl,yb,zb)); m=m.to_4x4(); m.translation=h0; b.matrix=mw.inverted()@m; bpy.context.view_layer.update()
    print('INFO arm',Z,'elbow',[round(x,2) for x in el],'dist',round(d.length,2),'bend',round(math.degrees((el-w).angle(sh2-el))))
TW={'R':1,'L':1}
EO={'R':.95,'L':.95}   # how far the elbow points outward
ar=load('r'); al=load('l'); REST={ar.name:ar.matrix_world.copy(),al.name:al.matrix_world.copy()}
eye=Vector((C.x,.36,1.25)); shR=Vector((C.x-.21,.38,.99)); shL=Vector((C.x+.21,.38,.99))
def onrim(a,side,ang):
    r=right*math.cos(ang)+up*math.sin(ang); t=-right*math.sin(ang)+up*math.cos(ang); p=C+r*R
    # fingers wrap from outside over the front: palm towards the hub, thumb along the rim upwards
    k=1 if side=='r' else -1; tt=t if side=='r' else -t
    back=(r*.55+n*.83).normalized()            # back of the hand faces out and to the driver
    fing=back.cross(tt)*(1 if side=='r' else 1); fing=tt.cross(back) if side=='r' else tt.cross(back)
    return p,r,tt,back,fing
exec(open('grasp.py').read())
WT=tree([wheel])
exec(open('act.py').read())
if os.environ.get('DUMP'):
    import json; bpy.context.view_layer.update()
    # wheel frame: origin = middle of the rim, columns = right (driver's), up along the rim, towards the driver
    FW=Matrix((right,up,n)).transposed().to_4x4(); FW.translation=C; FK=Matrix.Translation(at)
    o_={}
    for a,S_ in((ar,'r'),(al,'l')): o_[S_]=dict(pose={b.name:[list(r) for r in b.matrix_basis] for b in a.pose.bones},wrist_in_wheel=[list(r) for r in FW.inverted()@a.matrix_world@REST[a.name].inverted()],wrist_from_knob_top=[list(r) for r in FK.inverted()@a.matrix_world@REST[a.name].inverted()])
    json.dump(o_,open(os.environ['DUMP'],'w')); os._exit(0)
cam=bpy.data.objects.new('c',bpy.data.cameras.new('c')); bpy.context.collection.objects.link(cam); cam.data.lens=LENS; cam.data.clip_start=.02
cam.location=eye; cam.rotation_euler=(LOOK-eye).to_track_quat('-Z','Y').to_euler()
s=bpy.context.scene; s.camera=cam
if len(sys.argv)>6:
    c2=eval(sys.argv[6]); cam.location=Vector(c2[0]); cam.rotation_euler=(Vector(c2[1])-cam.location).to_track_quat('-Z','Y').to_euler(); cam.data.lens=c2[2]
w=s.world=bpy.data.worlds.new('w'); w.use_nodes=True; T=w.node_tree; e=T.nodes.new('ShaderNodeTexEnvironment'); e.image=bpy.data.images.load('/mnt/project-files/truck-game/hdri/kloofendal_48d_partly_cloudy_puresky_2k.hdr'); T.links.new(e.outputs[0],T.nodes['Background'].inputs[0]); mp=T.nodes.new('ShaderNodeMapping'); tc=T.nodes.new('ShaderNodeTexCoord'); mp.inputs['Rotation'].default_value=(0,0,math.radians(150)); T.links.new(tc.outputs['Generated'],mp.inputs[0]); T.links.new(mp.outputs[0],e.inputs[0])
s.render.engine='CYCLES'; s.cycles.samples=SMP; s.cycles.use_denoising=True; s.render.resolution_x=W; s.render.resolution_y=H; s.render.filepath=os.path.abspath(out); s.view_settings.view_transform='AgX'; s.view_settings.exposure=.9; bpy.ops.render.render(write_still=True)
