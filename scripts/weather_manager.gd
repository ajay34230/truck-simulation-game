extends Node
class_name WeatherManager
## Low-cost camera-local weather. Grip & wind are independent of graphics.
const NAMES = ["Clear","Light rain","Heavy rain","Thunderstorm","Fog","Snowfall","Dust storm","Snowstorm","Cloudy","Strong wind","Mountain mist","Desert haze"]
const GRIP = [1.0,0.88,0.74,0.70,0.95,0.60,0.78,0.42,1.0,1.0,0.91,1.0]
const VISIBILITY = [1600.0,850.0,350.0,220.0,100.0,480.0,130.0,120.0,1250.0,1500.0,220.0,1050.0]
const WIND = [0.0,0.08,0.18,0.48,0.02,0.12,0.42,0.45,0.03,0.50,0.05,0.04]
## Grip left by lying snow and blown sand on a hard road; a loose road changes less.
const SNOW_GRIP = {5:0.60,7:0.42}
const SAND_FILM: float = 0.78
const SOUND: float = 343.0 # m/s
## Share of the open-field wind that reaches the road, by region.
const EXPOSED = [1.1,1.0,0.6,0.5,1.1,0.85,1.2,0.9,0.7,0.7]
const DARK = [0.0,0.13,0.35,0.61,0.18,0.18,0.30,0.34,0.28,0.05,0.16,0.04]
# How fast open goods get wet, 1 = heavy rain. Snow wets them slowly.
const DRIES: float = 45.0 # seconds
const SOAK = [0.0,0.45,1.0,1.0,0.0,0.20,0.0,0.30,0.0,0.0,0.0,0.0]
## Thin clouds that drift over the sky picture; they thin out towards the edge of the layer.
## Real clouds in one strip that turns slowly round the sky, in front of the still sky picture (tools/make_cloud_ring.py).
const CLOUD_CODE := "shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform sampler2D pic : source_color, filter_linear_mipmap, repeat_enable;
uniform vec3 colour = vec3(1.0); // of the lit tops, in light
uniform float amount = 0.0;
uniform float drift = 0.0;
void vertex() {
	vec4 at = PROJECTION_MATRIX * vec4(mat3(VIEW_MATRIX) * (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz, 1.0);
	at.z = -at.w * 0.9999998; // behind all land, just before the sky
	POSITION = at;
}
void fragment() {
	vec4 t = texture(pic, vec2(UV.x + drift, UV.y));
	ALBEDO = colour * t.rgb;
	ALPHA = t.a * amount * step(UV.y, 1.0);
}"
## The clouds are grey, so grey and alpha are enough: the same picture in half the memory (5 MB less).
static func _cloud_picture() -> Texture2D:
	var file: Texture2D = load(CLOUDS); var image: Image = file.get_image() if file!=null else null
	if image==null or image.is_empty() or image.is_compressed(): return file
	image.convert(Image.FORMAT_LA8); return ImageTexture.create_from_image(image)
const CLOUDS := "res://assets/realism/fx/clouds_ring.webp"
const THUNDER = preload("res://assets/audio/places/thunder.ogg")
var target: int = 0
var grip: float = 1.0
var wind: float = 0.0
var visibility_m: float = 1600.0
var darkness: float = 0.0
var wetness: float = 0.0
var snow_cover: float = 0.0 # 0..1, fresh snow lying on the road
var dust: float = 0.0 # 0..1, sand in the air and as a film on hard roads
var sight_m: float = 1600.0 # how far one can see now, with gusts of rain, dust or snow
var _snow_grip: float = 0.60
var _strikes: int = 0
var soaking: float = 0.0
var time_s: float = 0.0
var _visual_timer: float = 0.0
var _next_flash: float = 16.0
var _flash: float = 0.0
var _thunder_due: float = -1.0
var _thunder_gain: float = 1.0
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
var _horizon: FarRing
var _dust: WheelDust
var _sprays: bool = false
var _dust_colour: Color = Color.WHITE
var _spray_colour: Color = Color.WHITE
var _smoke: WheelDust
var _sand: WheelDust
var _puffs: int = -1 # weather quality the puffs were made for
## The real sky picture. The painted sky below it stays for the setting "Painted" and for missing files.
var real: RealSky = null
var _painted: Sky
var _cloud_mat: ShaderMaterial
var _cloud_now: float = 0.0
var _no_clouds: bool = false # automatic graphics
var _lean: bool = false
var _thunder: AudioStreamPlayer
var _headless: bool
var _particle_kind: int = -1
var _particle_budget: int = 0

## What the sky of each region does, as shares: normal difficulty, and what is added on hard.
const SKIES: Array = [
	[{0:28,8:18,10:20,9:8,1:12,4:8,5:6},{5:12,10:12,2:12,3:6,4:6}],
	[{0:44,11:32,9:12,8:8,6:4},{6:28,9:10}],
	[{0:40,8:28,1:18,2:7,4:7},{2:16,3:10,4:8}],
	[{0:28,8:24,1:24,10:14,2:10},{2:18,3:14,4:8}],
	[{0:24,8:20,5:42,9:8,4:6},{7:22,5:10,4:8}],
	[{0:42,8:26,1:16,4:9,9:7},{2:16,4:10,3:8}],
	[{0:36,8:24,1:18,9:14,2:8},{3:16,2:14,9:8}],
	[{0:42,9:26,8:22,1:10},{9:16,2:12,3:10}],
	[{0:30,8:32,1:18,4:12,2:8},{2:16,4:12,3:8}],
	[{0:28,8:18,1:24,2:18,10:12},{2:16,3:18,10:6}]
]
static var always: int = -1 # tests put a kind here to get the same sky every time
const SEVERE: Array = [3,4,6,7]
## Share of a kind at day, sunrise, sunset and night. Mist lies in the morning, sand flies by day.
const HOURS: Dictionary = {4:[0.3,2.4,0.7,1.5],10:[0.6,2.0,0.9,1.4],6:[1.0,0.6,1.0,0.0],11:[1.2,0.7,1.0,0.0],3:[0.8,0.6,1.4,1.3]}

## The weather of one trip. The trip's own id decides, so every trip has its own and a saved
## trip comes back in the same weather. Easy stays mild; a job against the clock is never severe.
static func mission_weather(journey_id: String, region: int, difficulty: int, hour: int, fast: bool = false) -> int:
	if always >= 0: return always
	if journey_id.is_empty(): return 0
	var sky: Array = SKIES[clampi(region,0,9)]; var shares: Dictionary = {}
	for part: int in (2 if difficulty >= 2 else 1):
		for kind: int in sky[part]:
			if difficulty <= 0 and not kind in [0,1,5,8,11] or fast and kind in SEVERE: continue
			shares[kind] = float(shares.get(kind,0.0))+float(sky[part][kind])*float(HOURS[kind][clampi(hour,0,3)] if HOURS.has(kind) else 1.0)
	var all: float = 0.0
	for kind: int in shares: all += shares[kind]
	var dice := RandomNumberGenerator.new(); dice.seed = hash("sky %d %s"%[region,journey_id])
	var roll: float = dice.randf()*all
	for kind: int in shares:
		roll -= shares[kind]
		if roll < 0.0: return kind
	return 0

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
		_painted=_env.sky
	if _headless: return
	real=RealSky.new()
	_cloud=MeshInstance3D.new()
	_cloud.mesh=FarRing._shape(); _cloud.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; _cloud.extra_cull_margin=16384.0
	_cloud.scale=Vector3(1,0.98,1); _cloud.position=Vector3(0,0.06,0)
	_cloud_mat=ShaderMaterial.new(); _cloud_mat.shader=Shader.new(); _cloud_mat.shader.code=CLOUD_CODE
	_cloud_mat.set_shader_parameter("pic",_cloud_picture()); _cloud_mat.render_priority=-100
	_cloud.material_override=_cloud_mat
	game.add_child(_cloud)
	_horizon=FarRing.new(); game.add_child(_horizon)
	_particles=CPUParticles3D.new()
	_particles.local_coords=true; _particles.amount=70; _particles.lifetime=0.8
	_particles.emission_shape=CPUParticles3D.EMISSION_SHAPE_BOX
	_particles.emission_box_extents=Vector3(11,4,12)
	_particles.direction=Vector3(0,-1,0); _particles.spread=9
	_particles.gravity=Vector3(0,-3,0)
	_particles.initial_velocity_min=12; _particles.initial_velocity_max=17
	_particles.emitting=false
	game.add_child(_particles)
	_thunder=AudioStreamPlayer.new(); _thunder.stream=THUNDER; _thunder.volume_db=-6; _thunder.bus=&"Weather"
	game.add_child(_thunder)
	reset(0,0)

func reset(region_id: int, selected_weather: int=0) -> void:
	_region=clampi(region_id,0,9)
	target=clampi(selected_weather,0,NAMES.size()-1)
	time_of_day=clampi(int(_game.quick_config.get("time_of_day",0)),0,3) if is_instance_valid(_game) and _game is Node and "quick_config" in _game else 0
	time_s=0.0; _visual_timer=0.3; _next_flash=16.0; _flash=0; _thunder_due=-1.0
	grip=1.0; wind=0.0; visibility_m=1600; darkness=0.0; wetness=0.0; soaking=0.0
	_choose_sky()
	snow_cover=0.0; dust=0.0; sight_m=1600.0; _strikes=0; _snow_grip=float(SNOW_GRIP.get(target,0.60))
	_apply_visuals()

## One sky for the trip: the trip's own id decides, among those that fit region, hour and weather.
func sky_name(id: String) -> String:
	return LookCatalogue.pick(LookCatalogue.skies_for(_region,time_of_day,target),"%s sky %d"%[id,_region])

func _choose_sky() -> void:
	if real==null or not is_instance_valid(_game): return
	var level: int=int(_game.settings_values.get("sky_quality",1)) if "settings_values" in _game else 0
	if level<=0: real.drop(); _paint_sky(); return
	var id: String=str(_game.journey_id) if "journey_id" in _game else ""
	var which: String=sky_name(id); var dice:=RandomNumberGenerator.new(); dice.seed=hash("turn "+id)
	# Inside a tunnel nobody sees the sky: the next region's is fetched on the second core and the truck drives on.
	if real.on and "tunnels" in _game and is_instance_valid(_game.tunnels) and _game.tunnels.cover>0.9: real.ask(which,level==1,dice.randf()*TAU); return
	if not real.show(which,level==1,dice.randf()*TAU): _paint_sky()

## Back to the painted sky and its even light.
func _paint_sky() -> void:
	if not _env or _painted==null or _env.sky==_painted: return
	_env.sky=_painted; _env.sky_rotation=Vector3.ZERO; _env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	_env.reflected_light_source=Environment.REFLECTION_SOURCE_BG; _env.tonemap_mode=Environment.TONE_MAPPER_LINEAR; _env.tonemap_exposure=1.0; _env.fog_light_energy=1.0; _env.adjustment_enabled=false; _env.adjustment_color_correction=null; _env.fog_aerial_perspective=0.0; _env.fog_sky_affect=1.0

func set_time(id: int) -> void:
	time_of_day=clampi(id,0,3); _choose_sky()
	_apply_visuals()

func set_weather(id: int) -> void:
	target=clampi(id,0,NAMES.size()-1)

func tick(delta: float) -> void:
	time_s+=delta
	if real!=null and real.waiting() and real.take(): _apply_visuals()
	var blend: float=1.0-exp(-delta/5.0)
	grip=lerpf(grip,float(GRIP[target]),blend)
	wind=lerpf(wind,float(WIND[target]),blend)
	visibility_m=lerpf(visibility_m,float(VISIBILITY[target]),blend)
	darkness=lerpf(darkness,float(DARK[target]),blend)
	var water: float=0.45 if target==1 else (1.0 if target in [2,3] else 0.0)
	wetness=lerpf(wetness,water,blend if water>=wetness else 1.0-exp(-delta/DRIES)) # wet at once, dry slowly: grip and shine use the same value
	soaking=lerpf(soaking,float(SOAK[target]),blend)
	snow_cover=lerpf(snow_cover,1.0 if target in [5,7] else 0.0,blend)
	dust=lerpf(dust,1.0 if target==6 else 0.0,blend)
	if target in [5,7]: _snow_grip=lerpf(_snow_grip,float(SNOW_GRIP[target]),blend)
	var gust: float=gust_at(time_s)
	# Rain, dust and snow come in waves; fog hangs still.
	sight_m=visibility_m*(1.0-(0.22*gust if target in [2,3,6,7] else 0.0))
	if is_instance_valid(_truck): _drive_truck(gust)
	if target==3 and time_s>=_next_flash:
		# Strikes 350 to 2,100 m away: the sound arrives later and softer from afar.
		_strikes+=1
		var away: float=350.0+1750.0*fposmod(float(_strikes)*0.618,1.0)
		_next_flash=time_s+22.0+5.0*sin(time_s); _flash=0.37*lerpf(1.0,0.45,(away-350.0)/1750.0)
		_thunder_due=time_s+away/SOUND; _thunder_gain=lerpf(1.0,0.35,(away-350.0)/1750.0)
	_flash=maxf(0.0,_flash-delta)
	if _thunder_due>=0 and time_s>=_thunder_due:
		_thunder_due=-1
		if not _headless and is_instance_valid(_thunder):
			var v: float=float(_game.settings_values.get("master_volume",1.0))*float(_game.settings_values.get("ambience_volume",0.6))/0.6
			if not bool(_game.settings_values.get("mute",false)) and v>0:
				_thunder.volume_db=-6+linear_to_db(v*_thunder_gain); _thunder.play()
	_visual_timer+=delta
	if _visual_timer>=0.20:
		_visual_timer=0
		_apply_visuals()
	if not _headless and is_instance_valid(_cloud):
		_particles.position=_camera.global_position+Vector3(0,3,0)

## 0..1, strength of the current gust. The same for everyone: no chance, no graphics.
static func gust_at(t: float) -> float:
	var wave: float=0.5+0.28*sin(t*0.65)+0.17*sin(t*1.73+1.1)+0.13*sin(t*0.21+0.4)
	return clampf(wave,0.0,1.0)

## Grip left by the weather on one road surface, 0..1.
static func road_grip(profile: Dictionary, wet: float, snow: float, snow_left: float, sand: float, speed: float) -> float:
	var loose: float=float(profile.get("dust",0.0))
	var kind: String=str(profile.get("name","asphalt"))
	var soaked: float=lerpf(1.0,float(profile.get("wet_grip",0.74)),clampf(wet,0.0,1.0))
	# Standing water lifts fast tyres off a hard road.
	if loose<0.3 and kind!="mud": soaked*=1.0-0.14*clampf(wet-0.5,0.0,0.5)*2.0*smoothstep(15.0,25.0,absf(speed))
	# A road that is already white or icy changes less than bare asphalt.
	var white: float=lerpf(snow_left,1.0,0.45) if kind=="snow" else (lerpf(snow_left,1.0,0.6) if kind=="ice" else snow_left)
	return soaked*lerpf(1.0,white,clampf(snow,0.0,1.0))*lerpf(1.0,lerpf(SAND_FILM,1.0,loose*0.8),clampf(sand,0.0,1.0))

## Fastest speed (m/s) at which a careful driver can still stop inside what is visible.
static func safe_speed(sight: float, road: float) -> float:
	var brake: float=clampf(road*4.0,0.8,2.5)
	return brake*(-1.5+sqrt(2.25+2.0*maxf(0.0,sight*0.75)/brake))

func _drive_truck(gust: float) -> void:
	var profile: Dictionary=_truck.road_profile if "road_profile" in _truck else {}
	var speed: float=float(_truck.speed_mps) if "speed_mps" in _truck else 0.0
	var other: float=lerpf(1.0,0.95 if target==4 else (0.91 if target==10 else 1.0),clampf((1600.0-visibility_m)/1400.0,0.0,1.0))
	var left: float=road_grip(profile,wetness,snow_cover,_snow_grip,dust,speed)*other
	_truck.weather_grip=left
	# The wind has a direction in the world and swings slowly around it, so a bend or a
	# U-turn changes the side it pushes from. Positive = towards the truck's right.
	var from: float=float(_region)*1.7+0.35*sin(time_s*0.07)
	var blow: Vector3=Vector3(cos(from),0.0,sin(from))
	var strength: float=wind*float(EXPOSED[_region])*(0.45+0.75*gust)
	var s: float=float(_truck.distance_m) if "distance_m" in _truck else 0.0
	if is_instance_valid(_world):
		if _world.has_method("_is_tunnel") and _world._is_tunnel(s): strength=0.0
		elif _world.has_method("_is_bridge") and _world._is_bridge(s): strength*=1.25
	var axes: Basis=_truck.global_basis if _truck is Node3D and _truck.is_inside_tree() else Basis.IDENTITY
	_truck.weather_wind=strength*blow.dot(axes.x)
	if "weather_headwind" in _truck: _truck.weather_headwind=strength*blow.dot(axes.z)
	if "weather_drag" in _truck:
		var soft: float=1.0 if str(profile.get("name","")) in ["mud","dirt"] else 0.25
		_truck.weather_drag=snow_cover*(0.018 if target==7 else 0.007)+wetness*0.010*soft
		if _truck.weather_drag<0.0001: _truck.weather_drag=0.0
	if "weather_wet" in _truck: _truck.weather_wet=wetness
	if "weather_dust" in _truck: _truck.weather_dust=dust if dust>0.001 else 0.0

## Trip rules that the player switched off take away the effect, never the picture.
func apply_rules(rules: Dictionary) -> void:
	if not is_instance_valid(_truck): return
	if not bool(rules.get("weather_traction",true)):
		_truck.weather_grip=1.0
		if "weather_drag" in _truck: _truck.weather_drag=0.0
	if not bool(rules.get("wind_sim",true)):
		_truck.weather_wind=0.0
		if "weather_headwind" in _truck: _truck.weather_headwind=0.0

## One short line when the weather asks for a slower speed, or nothing.
func warning(speed: float) -> String:
	var here: float=float(_truck.weather_grip) if is_instance_valid(_truck) else grip
	var limit: float=safe_speed(sight_m,here)
	if absf(speed)>limit+1.0:
		var name: String="Fog"
		if target in [1,2,3]: name="Heavy rain"
		elif target==6: name="Dust storm"
		elif target in [5,7]: name="Snow"
		return "%s • keep under %d km/h"%[name,maxi(10,int(limit*3.6/5.0)*5)]
	if absf(speed)>8.0 and is_instance_valid(_truck) and absf(float(_truck.weather_wind))>0.42: return "Strong gusts • hold the wheel"
	return ""

## How much of the cloud layer the player should see, 0 to 1.
func cloud_goal() -> float:
	if _no_clouds or not bool(_game.settings_values.get("cloud_layer",true)): return 0.0
	return (clampf(0.45+darkness*0.9,0.0,0.95))*(1.0-dust)

## Automatic graphics: clouds go first, then half of what falls or blows.
func lighten(no_clouds: bool, lean: bool) -> void:
	_no_clouds=no_clouds
	if lean!=_lean: _lean=lean; _apply_visuals()

static func flash_light(amount: float, settings: Dictionary) -> float:
	if bool(settings.get("reduced_motion",false)) or not bool(settings.get("lightning_flash",true)): return 0.0
	return amount*4.0

## The phone renderer adds a light with shadows in a second step that comes out
## brighter. This keeps the picture the same with shadows on and off.
const SHADOW_LIGHT: float = 0.25
const REAL_SHADOW_LIGHT: float = 0.24 # the same under the real sky

## Automatic graphics closes the view behind a haze. Only the picture: sight_m, the warnings and the
## grip stay those of the weather. 0 switches it off.
const VIEW_EDGE: float = 1.35 # nothing is drawn beyond this share of the limit
var view_limit_m: float = 0.0
func set_view_limit(metres: float) -> void:
	view_limit_m=metres
	_apply_fog()

func _apply_fog() -> void:
	if not _env: return
	if view_limit_m>0.0 and view_limit_m<sight_m:
		# Clear near the truck, closed at the far edge.
		_env.fog_enabled=true; _env.fog_mode=Environment.FOG_MODE_DEPTH; _env.fog_density=1.0
		_env.fog_depth_begin=view_limit_m*0.45; _env.fog_depth_end=view_limit_m*VIEW_EDGE; _env.fog_depth_curve=1.0
		return
	_env.fog_mode=Environment.FOG_MODE_EXPONENTIAL
	_env.fog_enabled=visibility_m<1450
	_env.fog_density=clampf(2.1/maxf(sight_m,40),0.001,0.035)
	if real!=null and real.on:
		_env.fog_enabled=true; _env.fog_density=RealSky.AIR if visibility_m>=1450 else maxf(RealSky.AIR,_env.fog_density)

func _apply_visuals() -> void:
	if not is_instance_valid(_game): return
	var settings: Dictionary=_game.settings_values
	var effects: int=clampi(int(settings.get("weather_quality",1)),0,2)
	if "quality" in _game and int(_game.quality)==0: effects=mini(effects,1)
	if bool(settings.get("battery_saver",false)): effects=mini(effects,1)
	if _lean: effects=mini(effects,1)
	var sky_dark: float=snappedf(darkness,0.05)
	var top_colors:Array[Color]=[Color("789fac"),Color("677d9e"),Color("526482"),Color("111d35")]
	var horizon_colors:Array[Color]=[Color("d3ddd0"),Color("f0b992"),Color("db946f"),Color("36455b")]
	var sky_top:Color=top_colors[time_of_day].lerp(Color("394b60") if time_of_day!=3 else Color("111723"),sky_dark)
	var horizon:Color=horizon_colors[time_of_day].lerp(Color("6f7882") if time_of_day!=3 else Color("242d3b"),sky_dark)
	if target in [6,11]: horizon=horizon.lerp(Color("bd986b"),0.35)
	if _sky and (_sky.sky_top_color!=sky_top or _sky.sky_horizon_color!=horizon):
		_sky.sky_top_color=sky_top; _sky.sky_horizon_color=horizon
	if _env:
		_env.fog_light_color=horizon
		_apply_fog()
		_env.ambient_light_energy=[0.8,0.66,0.58,0.21][time_of_day]-darkness*(0.12 if time_of_day==3 else 0.45)
	if is_instance_valid(_world): _world.set_wetness(wetness)
	if _sun:
		var flash: float=flash_light(_flash,settings)
		_sun.light_color=[Color("ffe2b5"),Color("ffd1a5"),Color("ffb17b"),Color("b8cafa")][time_of_day]
		_sun.rotation_degrees=Vector3([-47.0,-12.0,-12.0,-45.0][time_of_day],[-32.0,-65.0,90.0,50.0][time_of_day],0)
		_sun.light_energy=float(settings.get("brightness",1.0))*float([1.0,0.85,0.72,0.18][time_of_day])*(1.0-darkness*0.75)*(SHADOW_LIGHT if _sun.shadow_enabled else 1.0)+flash
	if real!=null and _env:
		if real.on!=(int(settings.get("sky_quality",1))>0): _choose_sky()
		if real.on:
			real.sand=snappedf(dust,0.05)
			real.light(_env,_sun,time_of_day,darkness,float(settings.get("brightness",1.0)),(REAL_SHADOW_LIGHT if time_of_day!=3 else 0.6) if _sun.shadow_enabled else 1.0); real.reflect(_env,int(settings.get("reflections",1)))
			_sun.light_energy+=flash_light(_flash,settings)*RealSky.SPARE; _apply_fog()
	if is_instance_valid(_truck) and _truck.has_method("set_lamp_share"): _truck.set_lamp_share(lamp_share())
	PumpLight.set_night(PumpLight.need(time_of_day,darkness),lamp_share()); RealModels.set_night(PumpLight.need(time_of_day,darkness),lamp_share())
	if _headless or not is_instance_valid(_particles): return
	var lit: Color=horizon if real==null or not real.on else real.haze(time_of_day)
	_horizon.show_region(_region); _horizon.light(lit,lamp_share(),clampf((minf(sight_m,visibility_m)-250.0)/1100.0,0.0,1.0)*(1.0-darkness*0.5))
	var tops: Color=_spared((lit.lerp(Color.WHITE,0.45) if time_of_day!=3 else lit)*(1.0-darkness*.4)).srgb_to_linear(); _cloud_mat.set_shader_parameter("colour",Vector3(tops.r,tops.g,tops.b)*(4.2 if time_of_day==0 else (2.4 if time_of_day!=3 else 1.4))*lerpf(1.0,0.34,clampf(wetness*1.6,0.0,1.0)))
	_make_puffs(effects)
	var kind: int=1 if target in [1,2,3] else (2 if target in [5,7] else (3 if target==6 else 0))
	var budget: int=0 if effects==0 else ([0,80,150][effects] if target in [1,5] else [0,150,280][effects])
	if kind!=_particle_kind or budget!=_particle_budget:
		_particle_kind=kind; _particle_budget=budget
		_particles.emitting=false
		if kind>0 and budget>0:
			_particles.amount=budget
			# Thin streaks, flakes and grains that fade out right in front of the eye, where they would look like blocks.
			var drop: PrimitiveMesh
			if kind==1: drop=BoxMesh.new(); drop.size=Vector3(.007,.42,.007)
			else: drop=SphereMesh.new(); drop.radius=.02 if kind==2 else .02; drop.height=drop.radius*2.0; drop.radial_segments=6; drop.rings=3
			var material:=StandardMaterial3D.new(); material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
			material.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA; material.distance_fade_mode=BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
			material.distance_fade_min_distance=1.5; material.distance_fade_max_distance=6.0
			material.albedo_color=_spared(Color("a9c6db") if kind==1 else (Color("edf5f5") if kind==2 else Color("b8a184"))); material.albedo_color.a=0.5 if kind==1 else (0.85 if kind==2 else 0.35)
			drop.material=material; _particles.mesh=drop
			_particles.direction=Vector3(.25,-1,0) if kind!=3 else Vector3(1,-.1,0)
			_particles.initial_velocity_min=12 if kind==1 else 1.5
			_particles.initial_velocity_max=18 if kind==1 else 5.0
			_particles.gravity=Vector3(0,-3,0) if kind==1 else Vector3(0,-.4,0)
			_particles.emitting=true

## Dust, smoke and blown sand for the chosen amount; none at all when it is off.
func _make_puffs(effects: int) -> void:
	if _puffs!=effects:
		_puffs=effects
		for d in [_dust,_smoke,_sand]:
			if is_instance_valid(d): d.queue_free()
		_dust=null; _smoke=null; _sand=null
		if effects==0: return
		_dust=WheelDust.make(0,[0,18,36][effects]); _smoke=WheelDust.make(1,[0,8,14][effects]); _sand=WheelDust.make(2,[0,14,26][effects])
		for d: WheelDust in [_dust,_smoke,_sand]: _game.add_child(d)
	if _dust==null: return
	var lit: Color=(Color("d3ddd0") if real==null or not real.on else real.haze(time_of_day)).srgb_to_linear()*lamp_share(); lit=lit.lerp(Color(lit.get_luminance(),lit.get_luminance(),lit.get_luminance()),0.6); var ground: Color=Color(_world._region.earth).srgb_to_linear()
	if ground.g>ground.r: ground=Color(0.50,0.37,0.24) # grass land: the dust is its soil, not its green
	ground=ground/maxf(0.05,maxf(ground.r,maxf(ground.g,ground.b))); var bright: float=[3.0,1.6,1.6,1.0][time_of_day]*(1.0-darkness*0.4)
	_dust_colour=lit*ground.lerp(Color.WHITE,0.55)*bright*1.2; _spray_colour=lit*Color(0.92,0.97,1.0)*bright*1.9; _tint_dust(); _smoke.tint(lit*0.75,0.35); _sand.tint(lit*ground.lerp(Color.WHITE,0.2)*bright*0.9,0.55)

func _tint_dust() -> void: _dust.tint(_spray_colour if _sprays else _dust_colour,0.85)

## Follows the truck: puffs come from both rear wheels and from the exhaust.
func _blow(active: bool) -> void:
	if _dust==null or not is_instance_valid(_truck) or not "speed_mps" in _truck: return
	var by: Transform3D=_truck.global_transform; var spec: Dictionary=_truck._spec; var back: float=float(spec.base)*0.5
	var much: float=WheelDust.raised(float(_truck.road_profile.get("dust",0.0)),float(_truck.speed_mps),wetness+snow_cover)
	_dust.global_position=by*Vector3(0,0.25,back+0.6); _dust.emission_shape=CPUParticles3D.EMISSION_SHAPE_POINTS
	var half: Vector3=by.basis*Vector3(float(spec.width)*0.42,0,0); _dust.emission_points=PackedVector3Array([half,-half])
	var spray: float=smoothstep(0.25,0.9,wetness)*(1.0-snow_cover)*smoothstep(6.0,20.0,absf(float(_truck.speed_mps))) # water thrown up by the same wheels
	if (spray>0.05)!=_sprays: _sprays=spray>0.05; _tint_dust()
	if _sprays: much=spray
	_dust.emitting=active and much>0.06; _dust.color.a=0.85*minf(1.0,much); _dust.speed_scale=(1.5 if _sprays else 1.0) if active else 0.0
	var pull: float=float(_truck._torque_build) if float(_truck.speed_mps)<16.0 else 0.0
	_smoke.global_position=by*Vector3(float(spec.width)*0.40,0.45,float(spec.length)*0.5-0.2); _smoke.emitting=active and pull>0.55; _smoke.speed_scale=_dust.speed_scale
	_sand.global_position=_camera.global_position+Vector3(-10,0,0); _sand.emitting=active and dust>0.15; _sand.color.a=0.5*dust; _sand.speed_scale=(0.7+wind*0.6) if active else 0.0

func lamp_share() -> float: return RealSky.SPARE if real!=null and real.on else 1.0

## A colour that no lamp lights, fitted to the exposure of the real sky.
func _spared(c: Color) -> Color:
	if real==null or not real.on: return c
	var a: Color=c.srgb_to_linear()*RealSky.SPARE; a.a=1.0; return a.linear_to_srgb()

func _process(_delta: float) -> void:
	if _headless or not is_instance_valid(_particles) or not is_instance_valid(_game): return
	var active: bool=not _game.paused and _game.delivery_phase not in ["menu","complete"]
	# A slow fade, never a blink: about six seconds from full to nothing.
	_cloud_now=move_toward(_cloud_now,cloud_goal(),_delta*0.14); _cloud.visible=_cloud_now>0.004
	if _cloud.visible:
		_cloud_mat.set_shader_parameter("amount",_cloud_now); _cloud_mat.set_shader_parameter("drift",fposmod(time_s*0.00035*(1.0+wind*4.0),1.0))
	_blow(active)
	_particles.visible=active
	_particles.speed_scale=1.0 if active else 0.0
	if not active and _thunder.playing: _thunder.stop()
