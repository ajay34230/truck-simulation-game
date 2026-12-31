# python3 phone.py NAME nearTris farTris : new light mesh with freshly baked colour, normal and roughness pictures; bones and movements stay
import bpy,sys,os,json,time
VOX={'chicken':170,'donkey':220,'goat':170,'crow':170,'wild-boar':200,'sheep':170}
def go(n,nt,ft):
    res=[]
    for tag,tr,sz in (('',nt,1024),('_far',ft,256)):
        bpy.ops.wm.read_factory_settings(use_empty=True); S=bpy.context.scene; bpy.ops.import_scene.gltf(filepath=f'glb/{n}.glb')
        for a in [o for o in bpy.data.objects if o.type=='ARMATURE']: a.data.pose_position='REST'
        ms=[o for o in S.objects if o.type=='MESH' and len(o.data.polygons)>200]
        for o in [o for o in S.objects if o.type=='MESH' and o not in ms]: bpy.data.objects.remove(o)
        hi=ms[0]; T=sum(len(o.data.loop_triangles) or len(o.data.polygons) for o in ms); assert len(ms)==1
        lo=hi.copy(); lo.data=hi.data.copy(); S.collection.objects.link(lo); lo.name=n; lo.data.name=n
        bpy.ops.object.select_all(action='DESELECT'); lo.select_set(True); bpy.context.view_layer.objects.active=lo
        bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.mesh.customdata_custom_splitnormals_clear() if lo.data.has_custom_normals else None; bpy.ops.mesh.remove_doubles(threshold=max(hi.dimensions)/max(hi.scale)*2e-4); bpy.ops.object.mode_set(mode='OBJECT')
        if n in VOX:   # feathers and fur made of loose pieces: one closed skin first, then the same bones
            G0=[g.name for g in lo.vertex_groups]; keep=[(q.name,q.object) for q in lo.modifiers if q.type=='ARMATURE']
            for q in list(lo.modifiers): lo.modifiers.remove(q)
            q=lo.modifiers.new('r','REMESH'); q.mode='VOXEL'; q.voxel_size=max(lo.dimensions)/max(lo.scale)/VOX[n]; bpy.ops.object.modifier_apply(modifier='r')
            if keep:
                lo.vertex_groups.clear(); [lo.vertex_groups.new(name=g) for g in G0]
                q=lo.modifiers.new('t','DATA_TRANSFER'); q.object=hi; q.use_vert_data=True; q.data_types_verts={'VGROUP_WEIGHTS'}; q.vert_mapping='POLYINTERP_NEAREST'; q.layers_vgroup_select_src='ALL'; q.layers_vgroup_select_dst='NAME'; bpy.ops.object.modifier_apply(modifier='t')
                q=lo.modifiers.new(keep[0][0],'ARMATURE'); q.object=keep[0][1]
        m=lo.modifiers.new('d','DECIMATE'); lo.data.calc_loop_triangles(); m.ratio=min(1,tr/len(lo.data.loop_triangles)); bpy.ops.object.modifier_move_to_index(modifier='d',index=0); bpy.ops.object.modifier_apply(modifier='d')
        while len(lo.data.uv_layers): lo.data.uv_layers.remove(lo.data.uv_layers[0])
        lo.data.uv_layers.new(name='UVMap'); bpy.ops.object.shade_smooth(); bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.uv.smart_project(angle_limit=1.25,island_margin=.004 if sz>500 else .01); bpy.ops.object.mode_set(mode='OBJECT')
        mat=bpy.data.materials.new(n); mat.use_nodes=True; N=mat.node_tree; b=N.nodes['Principled BSDF']; lo.data.materials.clear(); lo.data.materials.append(mat)
        I={k:bpy.data.images.new(f'{n}{tag}_{k}',sz,sz,is_data=k!='colour') for k in('colour','normal','rough')}; X={}
        for k,i in I.items(): X[k]=N.nodes.new('ShaderNodeTexImage'); X[k].image=i
        S.render.engine='CYCLES'; S.cycles.samples=1; S.cycles.device='CPU'; S.render.threads_mode='FIXED'; S.render.threads=1; B=S.render.bake; B.use_selected_to_active=True; d=max(max(v.co[k] for v in hi.data.vertices)-min(v.co[k] for v in hi.data.vertices) for k in range(3)); e=.05 if tag else .025; wd=max(hi.dimensions); print('DIM',n,d,wd,tuple(hi.matrix_world.to_scale())); B.cage_extrusion=max(d,wd)*e; B.max_ray_distance=max(d,wd)*e*2.5; B.margin=6 if sz>500 else 2; B.use_pass_direct=False; B.use_pass_indirect=False; B.use_pass_color=True
        # colour is baked as plain light so shiny parts do not come out black
        hm=hi.data.materials[0].node_tree; hb=next(x for x in hm.nodes if x.type=='BSDF_PRINCIPLED'); hb.inputs['Metallic'].default_value=0
        for l in list(hb.inputs['Metallic'].links): hm.links.remove(l)
        hi.select_set(True); bpy.context.view_layer.objects.active=lo
        for k,ty in(('colour','DIFFUSE'),('normal','NORMAL'),('rough','ROUGHNESS')):
            if tag and k!='colour': continue
            N.nodes.active=X[k]; bpy.ops.object.bake(type=ty)
        N.links.new(X['colour'].outputs[0],b.inputs['Base Color']); b.inputs['Metallic'].default_value=0; b.inputs['Roughness'].default_value=.85
        if not tag:
            N.links.new(X['rough'].outputs[0],b.inputs['Roughness']); nm=N.nodes.new('ShaderNodeNormalMap'); N.links.new(X['normal'].outputs[0],nm.inputs['Color']); N.links.new(nm.outputs[0],b.inputs['Normal'])
        else: [N.nodes.remove(X[k]) for k in('normal','rough')]
        for i in I.values(): i.pack()
        for a in [o for o in bpy.data.objects if o.type=='ARMATURE']: a.data.pose_position='POSE'
        bpy.data.objects.remove(hi); lo.data.calc_loop_triangles(); res.append(len(lo.data.loop_triangles))
        bpy.ops.export_scene.gltf(filepath=f'small/{n}{tag}.glb',export_format='GLB',export_image_format='JPEG',export_image_quality=88,export_animation_mode='ACTIONS')
    json.dump([T]+res,open(f'small/{n}.json','w')); return res
if __name__=='__main__':
    os.chdir('/root/g3'); t=time.time(); print(sys.argv[1],go(sys.argv[1],int(sys.argv[2]),int(sys.argv[3])),round(time.time()-t))
