class_name RealismKit
extends RefCounted
## The shared surfaces of the realistic look (step P02.6). Every use of a surface gets the same material, so the
## phone holds each picture once. Nothing here keeps a surface alive: when the last thing that wears it is gone,
## for example with its region, its pictures leave the memory as well.
const FOLDER := "res://assets/realism/surfaces/"
## Metres that one picture covers, depth of the bumps, and a tint that brings the surfaces to one brightness.
const SURFACES := {
	"asphalt":[4.0,0.9,Color(1,1,1)], "asphalt_worn":[4.0,1.0,Color(1,1,1)], "gravel_road":[3.5,1.0,Color(1,1,1)],
	"sandy_gravel":[3.5,1.0,Color(0.86,0.86,0.86)], "sand":[6.0,0.8,Color(1,1,1)], "cracked_earth":[4.0,1.0,Color(0.72,0.66,0.6)],
	"red_rock":[6.0,1.2,Color(1,1,1)], "stones":[7.0,1.0,Color(1,1,1)], "rocky_ground":[6.0,1.1,Color(1,1,1)],
	"concrete":[3.0,0.8,Color(1,1,1)], "leather":[0.6,0.7,Color(1,1,1)],
	"road_cracks":[4.0,1.0,Color(1,1,1)], "smudges":[1.0,0.3,Color(1,1,1)]
}
## How much of a surface is drawn: 0 colour, 1 with bumps, 2 with its own shine and dark corners too.
const COLOUR: int = 0
const BUMPS: int = 1
const FULL: int = 2
static var detail: int = FULL
static var _worn: Dictionary = {} # name -> WeakRef of the material

static func has(name: String) -> bool: return SURFACES.has(name) and ResourceLoader.exists(FOLDER+name+"_c.webp")
static func metres(name: String) -> float: return float(SURFACES[name][0]) if SURFACES.has(name) else 4.0

## The material of a surface, for meshes whose UV counts in metres. Null when there is no such surface.
static func surface(name: String) -> ORMMaterial3D:
	var kept: WeakRef = _worn.get(name); var mat: ORMMaterial3D = kept.get_ref() if kept!=null else null
	if mat!=null or not has(name): return mat
	mat = ORMMaterial3D.new(); mat.resource_name = name
	mat.albedo_texture = load(FOLDER+name+"_c.webp"); mat.albedo_color = SURFACES[name][2]
	mat.uv1_scale = Vector3.ONE/metres(name); mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	_worn[name] = weakref(mat); _dress(name,mat)
	return mat

## More or less detail for every surface that is in use, at once.
static func set_detail(level: int) -> void:
	detail = clampi(level,COLOUR,FULL)
	for name: String in _worn.keys():
		var mat: ORMMaterial3D = (_worn[name] as WeakRef).get_ref()
		if mat==null: _worn.erase(name)
		else: _dress(name,mat)

static func in_memory() -> Array: return _worn.keys().filter(func(n: String) -> bool: return (_worn[n] as WeakRef).get_ref()!=null)

static func _dress(name: String, mat: ORMMaterial3D) -> void:
	mat.normal_enabled = detail>=BUMPS; mat.normal_scale = SURFACES[name][1]
	mat.normal_texture = load(FOLDER+name+"_n.webp") if detail>=BUMPS else null
	mat.orm_texture = load(FOLDER+name+"_orm.webp") if detail>=FULL else null
	mat.roughness = 1.0 if detail>=FULL else 0.85; mat.metallic = 1.0 if detail>=FULL else 0.0
	mat.ao_enabled = detail>=FULL
