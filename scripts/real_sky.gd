class_name RealSky
extends RefCounted
## A real sky picture behind the land and as its light (steps P03.1, P03.2, P03.7). One picture is in memory at a time.
## The painted sky stays the fallback: without a picture `on` is false and nothing here is used.
const FOLDER := "res://assets/realism/skies/"
const CODE := "shader_type sky;
uniform sampler2D pic : source_color, filter_linear, repeat_enable;
uniform float energy = 1.0;
uniform float grey = 0.0;
uniform vec3 tint = vec3(1.0);
void sky() {
	vec3 c = texture(pic, SKY_COORDS).rgb;
	// Half a step of noise hides the steps of 8 bits in a smooth sky.
	c += (fract(sin(dot(FRAGCOORD.xy, vec2(12.9898, 78.233))) * 43758.5453) - 0.5) / 128.0 * sqrt(max(c, vec3(0.0)));
	c = clamp(c, vec3(0.0), vec3(0.93));
	c = c / (1.0 - c);
	c = mix(c, vec3(dot(c, vec3(0.2126, 0.7152, 0.0722))), grey) * tint;
	c *= energy;
	COLOR = c * 0.4; // SPARE
}"
## All light is drawn at this share. Whenever the 3D picture is smaller than the screen or a colour step follows,
## it holds nothing brighter than 1, so bright sky and sand would turn flat; `curve` brings the light back.
const SPARE := 0.4
## From light to screen like a camera film: soft in the bright parts, white only at 1/SPARE. One look-up per dot.
static var _curve: ImageTexture
static func curve() -> ImageTexture:
	if _curve!=null: return _curve
	var film := func(x: float) -> float: return lerpf(x*(2.51*x+0.03)/(x*(2.43*x+0.59)+0.14),1.25*x*(1.0+x*0.2)/(1.0+x),0.6)
	var strip := Image.create(256,1,false,Image.FORMAT_RGB8); var most: float = film.call(FILM/SPARE)
	for i in 256:
		var light: float = Color(i/255.0,0,0).srgb_to_linear().r/SPARE
		var y: float = Color(film.call(light*FILM)/most,0,0).linear_to_srgb().r
		strip.set_pixel(i,0,Color(y,y,y))
	_curve = ImageTexture.create_from_image(strip)
	return _curve
const FILM := 0.9 # how much light the film takes
## Brightness of the sky by the hour: day, sunrise, sunset, night.
const ENERGY := [0.62,0.42,0.42,0.15]
## The sun lamp by the hour, before weather. A low sun is weaker.
const LAMP := [1.3,1.2,1.2,0.32]
## Light from the whole sky by the hour, the same for every picture.
const FILL := [0.3,0.27,0.24,0.12]
const LAMP_COLOUR := [Color("fff1dc"),Color("ffc48e"),Color("ffb070"),Color("a9c2ff")]
var on: bool = false
var name: String = ""
var info: Dictionary = {}
var sky: Sky
var turn: float = 0.0 # the sky is turned by this much round the land
var _mat: ShaderMaterial
var _task: int = -1
var _box: Dictionary = {} # what the second core brings: which, small, turned, pic
var _small: bool = false

func _init() -> void:
	_mat = ShaderMaterial.new(); _mat.shader = Shader.new(); _mat.shader.code = CODE
	sky = Sky.new(); sky.sky_material = _mat; sky.process_mode = Sky.PROCESS_MODE_INCREMENTAL; sky.radiance_size = Sky.RADIANCE_SIZE_64

static func there(which: String) -> bool: return ResourceLoader.exists(FOLDER+which+".webp") and FileAccess.file_exists(FOLDER+which+".json")

## Fetches a sky on the second core, for a change out of sight (in a tunnel). The old picture leaves the memory
## first; `take` puts the new one up when it is there.
func ask(which: String, small: bool = false, turned: float = 0.0) -> void:
	_finish()
	if which==name and small==_small: turn = turned; return
	if not there(which): return
	_mat.set_shader_parameter("pic",null)
	_box = {"which":which,"small":small,"turned":turned}; _task = WorkerThreadPool.add_task(_fetch.bind(_box),false,"next sky")
func waiting() -> bool: return _task>=0
func take() -> bool:
	if _task<0 or not WorkerThreadPool.is_task_completed(_task): return false
	var box: Dictionary = _box; _finish()
	if box.get("pic")==null: name = ""; return false
	turn = box.turned; _put_up(box.which,box.small,box.pic); return true

func _finish() -> void:
	if _task>=0: WorkerThreadPool.wait_for_task_completion(_task)
	_task = -1; _box = {}

static func _fetch(box: Dictionary) -> void:
	# Past the resource memory, so that nothing keeps the big picture when only half of it is wanted.
	var pic: Texture2D = ResourceLoader.load(FOLDER+str(box.which)+".webp","Texture2D",ResourceLoader.CACHE_MODE_IGNORE)
	if pic!=null and bool(box.small):
		var image: Image = pic.get_image(); image.shrink_x2(); pic = ImageTexture.create_from_image(image)
	box["pic"] = pic

## Puts a sky up at once and lets the old one go. `small` halves it for phones with little picture memory.
func show(which: String, small: bool = false, turned: float = 0.0) -> bool:
	_finish()
	if not there(which): drop(); return false
	turn = turned
	if which!=name or small!=_small or in_memory()==null:
		_mat.set_shader_parameter("pic",null)
		var box: Dictionary = {"which":which,"small":small}; _fetch(box)
		if box.pic==null: drop(); return false
		_put_up(which,small,box.pic)
	on = true
	return true

func _put_up(which: String, small: bool, pic: Texture2D) -> void:
	_mat.set_shader_parameter("pic",pic); _small = small; on = true
	info = JSON.parse_string(FileAccess.get_file_as_string(FOLDER+which+".json")); name = which

## Mirrored sky on shiny things: 0 off, 1 soft, 2 sharp.
func reflect(env: Environment, level: int) -> void:
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED if level<=0 else Environment.REFLECTION_SOURCE_SKY
	var size: Sky.RadianceSize = Sky.RADIANCE_SIZE_256 if level>=2 else Sky.RADIANCE_SIZE_64
	if sky.radiance_size!=size: sky.radiance_size = size

func drop() -> void:
	_finish(); on = false; name = ""; info = {}; _mat.set_shader_parameter("pic",null)

func in_memory() -> Texture2D: return _mat.get_shader_parameter("pic")

## Where the light comes from: the bright spot of the picture, never lower than a lamp can stand.
func sun_direction(lowest: float = 9.0) -> Vector3:
	var high: float = deg_to_rad(clampf(float(info.get("sun_height",45.0)),lowest,80.0)); var yaw: float = deg_to_rad(float(info.get("sun_yaw",0.0)))
	return Basis(Vector3.UP,turn)*Vector3(sin(yaw)*cos(high),sin(high),-cos(yaw)*cos(high))

## 1 for a clear sun, 0 for a closed sky.
func sun_strength() -> float: return 0.0 if (info.get("sun_colour",[]) as Array).is_empty() else 1.0

func sun_colour(hour: int) -> Color:
	var c: Array = info.get("sun_colour",[]); var usual: Color = LAMP_COLOUR[hour]
	return usual if c.size()<3 or hour==3 else usual.lerp(Color(float(c[0]),float(c[1]),float(c[2])).linear_to_srgb(),0.4)

## 0 to 1: a dust storm. Sky, haze and far land sink into the colour of the sand.
var sand: float = 0.0
const SAND := Vector3(1.32,0.98,0.62)

## Colour of the haze, from the picture just over the horizon.
func haze(hour: int) -> Color:
	var sum := Vector3.ZERO; var ring: Array = info.get("horizon",[])
	for c: Array in ring: sum += Vector3(float(c[0]),float(c[1]),float(c[2]))
	sum *= ENERGY[hour]*float(LookCatalogue.DIM.get(name,1.0))/maxf(1.0,ring.size()); sum = sum/(Vector3.ONE+sum*0.4)
	if hour==3: sum *= Vector3(0.72,0.88,1.25)
	if sand>0.0: sum = sum.lerp(SAND*maxf(0.34 if hour!=3 else 0.02,sum.dot(Vector3(0.2126,0.7152,0.0722))),sand)
	return Color(sum.x,sum.y,sum.z).linear_to_srgb()

## Light of sky and sun for the hour and the weather. `dark` is WeatherManager.darkness, 0 to about 0.6.
func light(env: Environment, sun: DirectionalLight3D, hour: int, dark: float, brightness: float, shadow_share: float) -> void:
	var closed: float = clampf(dark*1.6,0.0,1.0)
	_put("energy",ENERGY[hour]*float(LookCatalogue.DIM.get(name,1.0))*(1.0-dark*0.35)); _put("tint",(Vector3(0.72,0.88,1.25) if hour==3 else Vector3.ONE).lerp(SAND*(1.0 if hour!=3 else 0.8),sand)); _put("grey",maxf(closed*0.6,sand*0.85))
	if env.sky!=sky: env.sky = sky
	env.background_mode = Environment.BG_SKY; env.sky_rotation = Vector3(0,turn,0)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	# Every sky gives its hour the same amount of light, whatever the picture is like. In the dark hours a part of
	# it is even, so that walls away from the bright side of the sky keep their shape.
	var full: float = ENERGY[hour]*float(LookCatalogue.DIM.get(name,1.0))*(1.0-dark*0.35); var parts: Array = info.get("sky_light",[0.45,0.45,0.45])
	var even := Vector3(float(parts[0]),float(parts[1]),float(parts[2]))*full
	if hour==3: even *= Vector3(0.72,0.88,1.25)
	# By day the ground throws warm light back, so shade is not as blue as the sky: walls stay white, skin stays skin.
	if hour!=3: even = even.lerp(Vector3(1.06,1.0,0.90)*even.dot(Vector3(0.2126,0.7152,0.0722)),0.7)
	env.ambient_light_energy = clampf(FILL[hour]*(1.0-dark*0.3)/maxf(0.01,even.dot(Vector3(0.2126,0.7152,0.0722))),0.3,14.0)
	env.ambient_light_color = Color(even.x*SPARE,even.y*SPARE,even.z*SPARE).linear_to_srgb(); env.ambient_light_sky_contribution = [0.35,0.5,0.5,0.45][hour]
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR; env.tonemap_exposure = 1.0
	env.fog_light_color = haze(hour); env.fog_light_energy = SPARE; env.adjustment_enabled = true; env.adjustment_color_correction = curve(); env.adjustment_saturation = 0.7 if hour==3 else 0.92; env.fog_aerial_perspective = lerpf(0.75,0.1,sand); env.fog_sky_affect = sand*0.75; env.fog_sun_scatter = 0.08 if hour in [1,2] else 0.0
	if sun==null: return
	sun.light_color = sun_colour(hour)
	sun.light_energy = brightness*LAMP[hour]*lerpf(0.12,1.0,sun_strength())*(1.0-closed*0.9)*shadow_share*SPARE
	var to: Vector3 = sun_direction(); sun.basis = Basis.looking_at(-to,Vector3.UP if absf(to.y)<0.98 else Vector3.RIGHT)

## Even clear air takes away colour with distance: about half of it at 1,500 m.
const AIR: float = 0.00045

func _put(key: String, value: Variant) -> void:
	if _mat.get_shader_parameter(key)!=value: _mat.set_shader_parameter(key,value)
