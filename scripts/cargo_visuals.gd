extends Node3D
class_name CargoVisuals
## Bounded visual cargo packets. Ledger simulation remains authoritative.
## No additional collision bodies or physics ticks for lost items.
const LIMIT:int=16
var _game
var _world
var _truck
var pool:Array[MeshInstance3D]=[]
var keys:Array[String]=[]
var timer:float=0.2
var _headless:bool=false
func setup(game,world,truck) -> void:
	_game=game; _world=world; _truck=truck
	_headless=DisplayServer.get_name()=="headless"
	if _headless:return
	var mesh:=BoxMesh.new(); mesh.size=Vector3(.66,.50,.58)
	var mat:=StandardMaterial3D.new(); mat.albedo_color=Color("b48a53"); mat.roughness=1.0; mesh.material=mat
	for i in range(LIMIT):
		var item:=MeshInstance3D.new(); item.mesh=mesh
		item.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		item.visible=false
		add_child(item); pool.append(item); keys.append("")
func _process(delta:float) -> void:
	if _headless or not is_instance_valid(_game):return
	timer+=delta
	if timer<0.20:return
	timer=0
	if _game.delivery_phase not in ["drive","quick"] or not "cargo_manifest" in _game:
		for node in pool:node.visible=false
		for i in range(LIMIT):keys[i]=""
		return
	var packets:Array=_game.cargo_manifest.packets
	for i in range(LIMIT):
		var item:=pool[i]
		if i>=packets.size() or absf(float(packets[i].s)-float(_truck.distance_m))>150.0:
			item.visible=false; keys[i]=""; continue
		var packet:Dictionary=packets[i]
		var key:String="%s:%s:%s"%[packet.s,packet.branch,packet.qty]
		if keys[i]!=key:
			keys[i]=key
			var pose:Dictionary=_world.pose(float(packet.s),int(packet.branch))
			# Beside the lane, close enough to stop and recover without leaving the corridor.
			var pos:Vector3=Vector3(pose.position)+Vector3(pose.right)*(float(pose.width)*0.33)+Vector3.UP*0.27
			item.position=pos
			item.rotation=Vector3(0.0,float(i)*0.73,0.0)
			item.scale=Vector3.ONE*clampf(pow(float(packet.qty),0.28),1.0,1.8)
		item.visible=true
