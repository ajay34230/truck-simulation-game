import bpy,numpy as np,math,sys
out,SL,BD,IN,ANG=sys.argv[1],*map(float,sys.argv[2:6])
bpy.ops.wm.read_factory_settings(use_empty=True)
NU,NV=48,96; L=.60; S0,S1=.235,.335
def prof(t):
    P=[(0,.034,.043),(.06,.042,.049),(.2,.048,.053),(.42,.053,.056),(.5,.054,.058),(.75,.062,.066),(1,.070,.078)]
    return [np.interp(t,[p[0] for p in P],[p[i] for p in P]) for i in(1,2)]
def line(s,ang):   # centre and direction at length s from the cuff, elbow bends to the thumb side
    n=60; y=z=0; ds=s/n
    for i in range(n):
        q=(i+.5)*ds; a=ang*np.clip((q-S0)/(S1-S0),0,1); y-=math.cos(a)*ds; z+=math.sin(a)*ds
    a=ang*np.clip((s-S0)/(S1-S0),0,1); return y,z,a
def grid(ang,k=1,ext=1):
    v=[]
    for j in range(NV+1):
        t=j/NV; A,B=prof(t); y,z,a=line(t*L*ext,ang)
        for i in range(NU):
            an=2*math.pi*i/NU; h=B*k*math.sin(an); v.append((A*k*math.cos(an),y+math.sin(a)*h,z+math.cos(a)*h))
    return v
F=[(j*NU+i,j*NU+(i+1)%NU,(j+1)*NU+(i+1)%NU,(j+1)*NU+i) for j in range(NV) for i in range(NU)]
def mk(n,v,f): m=bpy.data.meshes.new(n); m.from_pydata(v,[],f); m.update(); o=bpy.data.objects.new(n,m); bpy.context.collection.objects.link(o); return o
def keys(o,k,ext=1):
    K=8
    for q in range(1,K+1):
        s=o.shape_key_add(name=str(q),from_mix=False); g=grid(math.radians(ANG)*q/K,k,ext)
        for i,c in enumerate(g): s.data[i].co=c
        f=1+q*4; s.value=0; s.keyframe_insert('value',frame=f-4); s.value=1; s.keyframe_insert('value',frame=f)
        if q<K: s.value=0; s.keyframe_insert('value',frame=f+4)
rng=np.random.default_rng(4)
s=mk('s',[(x+rng.normal()*.0005,y*SL,z+rng.normal()*.0005) for x,y,z in grid(0)],F); s.shape_key_add(name='b'); keys(s,1)
g=s.vertex_groups.new(name='p')
for j in range(NV+1):
    t=j/NV
    if t<.02 or t>.965: g.add([j*NU+i for i in range(NU)],1,'REPLACE')
arm=mk('arm',grid(0,IN,1.03),F); arm.shape_key_add(name='b'); keys(arm,IN,1.03); arm.modifiers.new('c','COLLISION'); arm.collision.thickness_outer=.002
c=s.modifiers.new('cl','CLOTH'); q=c.settings; q.quality=8; q.mass=.3; q.tension_stiffness=30; q.compression_stiffness=30; q.shear_stiffness=10; q.bending_stiffness=BD; q.tension_damping=q.compression_damping=10; q.air_damping=2; q.vertex_group_mass='p'; q.pin_stiffness=1; q.effector_weights.gravity=.3
cs=c.collision_settings; cs.collision_quality=3; cs.distance_min=.002; cs.use_self_collision=True; cs.self_distance_min=.002
S=bpy.context.scene; S.frame_end=50; c.point_cache.frame_end=50
for f in range(1,51): S.frame_set(f)
e=s.evaluated_get(bpy.context.evaluated_depsgraph_get()); v=np.array([x.co[:] for x in e.data.vertices]); np.save(out+'.npy',v); print('SIM',v.min(0),v.max(0))
