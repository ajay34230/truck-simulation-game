extends Node
class_name WeatherManager
## Low-cost camera-local weather. Grip & wind are independent of graphics.
const NAMES = ["Clear","Light rain","Heavy rain","Thunderstorm","Fog","Snowfall","Dust storm","Snowstorm","Cloudy","Strong wind","Mountain mist","Desert haze"]
const GRIP = [1.0,0.88,0.74,0.70,0.95,0.60,0.78,0.42,1.0,1.0,0.91,1.0]
const VISIBILITY = [1600.0,850.0,350.0,220.0,100.0,480.0,130.0,120.0,1250.0,1500.0,220.0,1050.0]
const WIND = [0.0,0.08,0.18,0.48,0.02,0.12,0.42,0.45,0.03,0.50,0.05,0.04]
const DARK = [0.0,0.13,0.35,0.61,0.18,0.18,0.30,0.34,0.28,0.05,0.16,0.04]
# How fast open goods get wet, 1 = heavy rain. Snow wets them slowly.
const SOAK = [0.0,0.45,1.0,1.0,0.0,0.20,0.0,0.30,0.0,0.0,0.0,0.0]
const CLOUD = preload("res://assets/environment/cloud_layer.png")
const THUNDER = preload("res://assets/environment/thunder.wav")
var target: int = 0
var grip: float = 1.0
var wind: float = 0.0
var visibility_m: float = 1600.0
var darkness: float = 0.0
var wetness: float = 0.0
var soaking: float = 0.0
var time_s: float = 0.0
var _visual_timer: float = 0.0
var _next_flash: float = 16.0
var _flash: float = 0.0
var _thunder_due: float = -1.0
var _region: int = 0
var time_of_day:int=0
var _game
var _world
var _truck
var _camera: Camera3D
var _env: Environment
var _sun: DirectionalLight3D
var _sky: ProceduralSkyMaterial
var _particles: CPUParticles3D
var _cloud: MeshInstance3D
var _cloud_mat: StandardMaterial3D
var _thunder: AudioStreamPlayer
var _headless: bool
var _particle_kind: int = -1
var _particle_budget: int = 0

static func career_weather(region:int,difficulty:int) -> int:
	# Stable profiles make contracts repeatable; transitions always blend from clear.
	var normal:Array[int]=[0,11,0,1,5,8,8,9,0,2]
	var hard:Array[int]=[10,6,1,4,7,1,9,6,2,3]
	if difficulty<=0: return 0
	return int(hard[clampi(region,0,9)] if difficulty>=2 else normal[clampi(region,0,9)])

func setup(game,world,truck,camera: Camera3D) -> void:
	_game=game; _world=world; _truck=truck; _camera=camera
	_headless=DisplayServer.get_name()=="headless"
	_sun=game.sun
	for node in game.get_children():
		if node is WorldEnvironment:
			_env=node.environment; break
	if _env and _env.sky:
		_sky=_env.sky.sky_material as ProceduralSkyMaterial
		_env.sky.radiance_size=Sky.RADIANCE_SIZE_32
	if _headless: return
	_cloud=MeshInstance3D.new()
	var plane:=PlaneMesh.new(); plane.size=Vector2(1400,1400)
	_cloud.mesh=plane; _cloud.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_cloud_mat=StandardMaterial3D.new()
	_cloud_mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	_cloud_mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	_cloud_mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	_cloud_mat.albedo_texture=CLOUD; _cloud_mat.albedo_color=Color(1,1,1,0.48)
	_cloud_mat.uv1_scale=Vector3(2.0,2.0,1.0)
	_cloud.material_override=_cloud_mat
	game.add_child(_cloud)
	_particles=CPUParticles3D.new()
	_particles.local_coords=true; _particles.amount=70; _particles.lifetime=0.8
	_particles.emission_shape=CPUParticles3D.EMISSION_SHAPE_BOX
	_particles.emission_box_extents=Vector3(11,4,12)
	_particles.direction=Vector3(0,-1,0); _particles.spread=9
	_particles.gravity=Vector3(0,-3,0)
	_particles.initial_velocity_min=12; _particles.initial_velocity_max=17
	_particles.emitting=false
	game.add_child(_particles)
	_thunder=AudioStreamPlayer.new(); _thunder.stream=THUNDER; _thunder.volume_db=-13
	game.add_child(_thunder)
	reset(0,0)

func reset(region_id: int, selected_weather: int=0) -> void:
	_region=clampi(region_id,0,9)
	target=clampi(selected_weather,0,NAMES.size()-1)
	time_of_day=clampi(int(_game.quick_config.get("time_of_day",0)),0,3) if is_instance_valid(_game) and _game is Node and "quick_config" in _game else 0
	time_s=0.0; _visual_timer=0.3; _next_flash=16.0; _flash=0; _thunder_due=-1.0
	grip=1.0; wind=0.0; visibility_m=1600; darkness=0.0; wetness=0.0; soaking=0.0
	_apply_visuals()
	if not _headless and is_instance_valid(_cloud): _cloud.position=_camera.global_position+Vector3(0,125,0)

func set_weather(id: int) -> void:
	target=clampi(id,0,NAMES.size()-1)

func tick(delta: float) -> void:
	time_s+=delta
	var blend: float=1.0-exp(-delta/5.0)
	grip=lerpf(grip,float(GRIP[target]),blend)
	wind=lerpf(wind,float(WIND[target]),blend)
	visibility_m=lerpf(visibility_m,float(VISIBILITY[target]),blend)
	darkness=lerpf(darkness,float(DARK[target]),blend)
	wetness=lerpf(wetness,0.45 if target==1 else (1.0 if target in [2,3] else 0.0),blend)
	soaking=lerpf(soaking,float(SOAK[target]),blend)
	if is_instance_valid(_truck):
		_truck.weather_grip=grip
		# Signed lateral acceleration; high-sided/empty combinations are evaluated by truck.
		_truck.weather_wind=wind*(0.68+0.32*sin(time_s*0.65))*sin(time_s*0.19+float(_region))
	if target==3 and time_s>=_next_flash:
		_next_flash=time_s+22.0+5.0*sin(time_s); _flash=0.37; _thunder_due=time_s+2.1
	_flash=maxf(0.0,_flash-delta)
	if _thunder_due>=0 and time_s>=_thunder_due:
		_thunder_due=-1
		if not _headless and is_instance_valid(_thunder):
			var v: float=float(_game.settings_values.get("master_volume",1.0))
			if not bool(_game.settings_values.get("mute",false)) and v>0:
				_thunder.volume_db=-13+linear_to_db(v); _thunder.play()
	_visual_timer+=delta
	if _visual_timer>=0.20:
		_visual_timer=0
		_apply_visuals()
	if not _headless and is_instance_valid(_cloud):
		_cloud.position=_camera.global_position+Vector3(0,125,0)
		_cloud_mat.uv1_offset=Vector3(fmod(time_s*0.002,1.0),fmod(time_s*0.0007,1.0),0)
		_particles.position=_camera.global_position+Vector3(0,3,0)

## The phone renderer adds a light with shadows in a second step that comes out
## brighter. This keeps the picture the same with shadows on and off.
const SHADOW_LIGHT: float = 0.25

func _apply_visuals() -> void:
	if not is_instance_valid(_game): return
	var settings: Dictionary=_game.settings_values
	var effects: int=clampi(int(settings.get("weather_quality",1)),0,2)
	if "quality" in _game and int(_game.quality)==0: effects=mini(effects,1)
	if bool(settings.get("battery_saver",false)): effects=mini(effects,1)
	var cloud_quality: bool=bool(settings.get("cloud_layer",true))
	var sky_dark: float=snappedf(darkness,0.05)
	var top_colors:Array[Color]=[Color("789fac"),Color("677d9e"),Color("526482"),Color("111d35")]
	var horizon_colors:Array[Color]=[Color("d3ddd0"),Color("f0b992"),Color("db946f"),Color("36455b")]
	var sky_top:Color=top_colors[time_of_day].lerp(Color("394b60") if time_of_day!=3 else Color("111723"),sky_dark)
	var horizon:Color=horizon_colors[time_of_day].lerp(Color("6f7882") if time_of_day!=3 else Color("242d3b"),sky_dark)
	if target in [6,11]: horizon=horizon.lerp(Color("bd986b"),0.35)
	if _sky and (_sky.sky_top_color!=sky_top or _sky.sky_horizon_color!=horizon):
		_sky.sky_top_color=sky_top; _sky.sky_horizon_color=horizon
	if _env:
		_env.fog_enabled=visibility_m<1450
		_env.fog_light_color=horizon
		_env.fog_density=clampf(2.1/maxf(visibility_m,40),0.001,0.035)
		_env.ambient_light_energy=[0.8,0.66,0.58,0.21][time_of_day]-darkness*(0.12 if time_of_day==3 else 0.45)
	if is_instance_valid(_world): _world.set_wetness(wetness)
	if _sun:
		var flash: float=0.0 if bool(settings.get("reduced_motion",false)) else _flash*4.0
		_sun.light_color=[Color("ffe2b5"),Color("ffd1a5"),Color("ffb17b"),Color("b8cafa")][time_of_day]
		_sun.rotation_degrees=Vector3([-47.0,-12.0,-12.0,-45.0][time_of_day],[-32.0,-65.0,90.0,50.0][time_of_day],0)
		_sun.light_energy=float(settings.get("brightness",1.0))*float([1.0,0.85,0.72,0.18][time_of_day])*(1.0-darkness*0.75)*(SHADOW_LIGHT if _sun.shadow_enabled else 1.0)+flash
	if _headless or not is_instance_valid(_particles): return
	_cloud.visible=cloud_quality
	var cloud_light:float=0.22 if time_of_day==3 else 1.0
	_cloud_mat.albedo_color=Color((1.0-darkness*.4)*cloud_light,(1.0-darkness*.4)*cloud_light,(1.0-darkness*.35)*cloud_light,0.28+darkness*.65)
	var kind: int=1 if target in [1,2,3] else (2 if target in [5,7] else (3 if target==6 else 0))
	var budget: int=0 if effects==0 else ([0,55,100][effects] if target in [1,5] else [0,100,180][effects])
	if kind!=_particle_kind or budget!=_particle_budget:
		_particle_kind=kind; _particle_budget=budget
		_particles.emitting=false
		if kind>0 and budget>0:
			_particles.amount=budget
			var box:=BoxMesh.new()
			box.size=Vector3(.016,.55,.016) if kind==1 else (Vector3(.055,.055,.055) if kind==2 else Vector3(.12,.05,.12))
			var material:=StandardMaterial3D.new(); material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
			material.albedo_color=Color("a9c6db") if kind==1 else (Color("edf5f5") if kind==2 else Color("b8a184"))
			box.material=material; _particles.mesh=box
			_particles.direction=Vector3(.25,-1,0) if kind!=3 else Vector3(1,-.1,0)
			_particles.initial_velocity_min=12 if kind==1 else 1.5
			_particles.initial_velocity_max=18 if kind==1 else 5.0
			_particles.gravity=Vector3(0,-3,0) if kind==1 else Vector3(0,-.4,0)
			_particles.emitting=true

func _process(_delta: float) -> void:
	if _headless or not is_instance_valid(_particles) or not is_instance_valid(_game): return
	var active: bool=not _game.paused and _game.delivery_phase not in ["menu","complete"]
	_cloud.position=_camera.global_position+Vector3(0,125,0)
	_cloud.visible=bool(_game.settings_values.get("cloud_layer",true))
	_particles.visible=active
	_particles.speed_scale=1.0 if active else 0.0
	if not active and _thunder.playing: _thunder.stop()
