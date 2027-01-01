# the four driving actions, copied from Ajay's reference videos (movement only). LHD stand-in cabin: for right-hand drive mirror everything.
E_=os.environ; ACT=mode; TURN=float(E_.get('TURN','0')); LENS=22; eye=Vector((C.x,.37,1.30)); LOOK=Vector((C.x-.05,-.42,.62))
G=dict(ang=17,phi=22,dev=10); G.update(eval(E_.get('G','{}')))
WS=1 if (right.cross(up)).dot(n)>0 else -1
PA={'r':ar,'l':al}; SH={'r':shR,'l':shL}
def wrist(a,side,X_,Y_,Z_):
    s=1 if side=='r' else -1; f=a.pose.bones[f'Forearm_{side.upper()}']; F=-(a.matrix_world@f.tail-a.matrix_world@f.head).normalized(); return math.degrees(math.asin(max(-1,min(1,-F.dot(X_)*s)))),math.degrees(math.atan2(F.dot(Z_),F.dot(Y_)))
def grip(side,deg):
    a=PA[side]; s=1 if side=='r' else -1; ang=math.radians(deg); r=right*math.cos(ang)+up*math.sin(ang); t=(-right*math.sin(ang)+up*math.cos(ang))*s; p=C+r*R; ob=45; phi=G['phi']; Z=side.upper()
    for it in range(7):
        ph=math.radians(phi); o=math.radians(ob); back=r*math.cos(ph)+n*math.sin(ph); X_=back*s; Y0=t.cross(X_); Z_=t*math.cos(o)-Y0*math.sin(o); Y_=Z_.cross(X_)
        place(a,side,X_,Y_,Vector((-.030*s,.074,.002)),p); ik(a,side.upper(),SH[side]); fl,dv=wrist(a,side,X_,Y_,Z_); 
        if it<6:
            ob=max(15,min(68,ob+.8*(dv-G['dev'])))
            if fl>26: EO[Z]=max(-.1,EO[Z]-.25); phi=max(8,phi-3)
    grasp(a,side,WT,push=-back,th=.1); ik(a,side.upper(),SH[side]); print('INFO wrist',side,'bend',round(fl),'side',round(dv),'ob',round(ob),'phi',phi,'EO',EO[Z])
def palm(side,deg,flex=(14,12,6),th=.12):      # open palm lying on the front of the rim
    a=PA[side]; s=1 if side=='r' else -1; ang=math.radians(deg); r=right*math.cos(ang)+up*math.sin(ang); p=C+r*R+n*.016
    el=SH[side]+Vector((-.13*s,-.12,-.24)); F=(p-el).normalized(); back=(n*.92+r*.25+Vector((0,.12,.12))).normalized(); Y_=(F-back*F.dot(back)).normalized(); X_=back*s
    place(a,side,X_,Y_,Vector((-.03*s,.070,.0)),p); grasp(a,side,WT,push=-back,relax=flex,close=False,th=th,thclose=False); ik(a,side.upper(),SH[side])
def horn(side):
    a=PA[side]; s=1 if side=='r' else -1; o=C+right*(.012*s)+up*.030; hit=WT.ray_cast(o+n*.3,-n)[0]; el=SH[side]+Vector((-.15*s,-.12,-.24)); F=(hit-el).normalized()
    back=(n*.80+up*.35+right*s*.42).normalized(); Y_=(F-back*F.dot(back)).normalized(); place(a,side,back*s,Y_,Vector((-.012*s,.176,.012)),hit+n*.004)
    grasp(a,side,WT,relax=(16,14,8),close=False,th=.25,thclose=False); 
    bn=a.pose.bones
    ik(a,side.upper(),SH[side])
def lever():
    global LV,at
    old=set(bpy.data.objects); bpy.ops.import_scene.gltf(filepath='/mnt/project-files/truck-game/models-from-ajay/original/automatic-gear-selector.glb'); new=[o for o in bpy.data.objects if o not in old]
    bpy.context.view_layer.update(); V=np.array([o.matrix_world@v.co for o in new if o.type=='MESH' for v in o.data.vertices]); k=.34/np.ptp(V[:,2]); top=V[V[:,2]>V[:,2].max()-.02*np.ptp(V[:,2])].mean(0); at=Vector((C.x-.36,-.02,.70))
    for o in new:
        if o.parent is None: o.matrix_world=Matrix.Translation(at)@Matrix.Rotation(math.pi,4,'Z')@Matrix.Scale(k,4)@Matrix.Translation(-Vector(top))@o.matrix_world
    bpy.context.view_layer.update(); LV=tree([o for o in new if 'lever' in o.name])
    for m in bpy.data.materials:
        if 'gear' in m.name and m.use_nodes:
            b=next((x for x in m.node_tree.nodes if x.type=='BSDF_PRINCIPLED'),None); L=b.inputs['Base Color'].links if b else None
            if L: h=m.node_tree.nodes.new('ShaderNodeHueSaturation'); h.inputs['Saturation'].default_value=.25; h.inputs['Value'].default_value=.35; s0=L[0].from_socket; m.node_tree.links.new(s0,h.inputs['Color']); m.node_tree.links.new(h.outputs[0],b.inputs['Base Color'])
def gear(back=(-.2,.35,.92),fing=(.1,-1,-.35),anc=(-.04,.072,.0),down=.02):
    b=Vector(G.get('gb',back)).normalized(); place(ar,'r',b,Vector(G.get('gf',fing)),Vector(G.get('ga',anc)),at+Vector((0,0,-G.get('gd',down)))); grasp(ar,'r',LV,push=-b,th=.2,thmax=1); ik(ar,'R',shR)
for o in bpy.data.objects:
    if 'steering_wheel' in o.name and TURN: o.matrix_world=Matrix.Translation(C)@Matrix.Rotation(math.radians(TURN)*WS,4,n)@Matrix.Translation(-C)@o.matrix_world
bpy.context.view_layer.update(); WT=tree([wheel])
lever()
if ACT=='drive': grip('r',G['ang']+TURN); grip('l',180-G['ang']+TURN)
if ACT=='gear': gear(); grip('l',180-G['ang']+TURN)
if ACT=='horn': horn('l'); grip('r',G['ang']+TURN)
if ACT=='roll': palm('l',float(E_.get('PALM','160'))); gear()
