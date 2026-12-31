class_name OwnPicture
extends Object
## Pictures the owner makes himself (docs/realism/OWN_PICTURES.md). Drop NAME.png, .webp or .jpg into this folder and it is used
## in place of the plain stand-in; a .png wins over the .jpg that stands in for it.
const FOLDER: String = "res://assets/realism/pictures/"

static func path(name: String) -> String:
	for ending: String in [".png",".webp",".jpg"]: if ResourceLoader.exists(FOLDER+name+ending): return FOLDER+name+ending
	return ""

## All pictures whose name starts like this, so that a new one is used as soon as it lies in the folder.
static var _lists: Dictionary = {}
static func named(start: String) -> Array[String]:
	if not _lists.has(start):
		var out: Array[String] = []
		for f: String in ResourceLoader.list_directory(FOLDER):
			var name: String = f.get_basename()
			if name.begins_with(start) and not out.has(name): out.append(name)
		out.sort(); _lists[start] = out
	return _lists[start]

## Paint shines a little, sheet metal more, printed cloth and paper not at all.
static var _stuff: Dictionary = {}
static func material(name: String) -> StandardMaterial3D:
	if not _stuff.has(name):
		var mat := StandardMaterial3D.new(); mat.albedo_texture = get_picture(name); mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC; mat.texture_repeat = false
		mat.roughness = 0.95 if name.begins_with("hoarding") or name.begins_with("poster") or name.begins_with("wall") else (0.45 if name.begins_with("sign") else 0.6)
		mat.metallic_specular = 0.2 if mat.roughness>0.9 else 0.5
		if name.begins_with("sign") or name=="poster_fair" or name=="shop_tyre": mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR; mat.alpha_scissor_threshold = 0.5
		_stuff[name] = mat
	return _stuff[name]

static func get_picture(name: String) -> Texture2D:
	var at: String = path(name); return load(at) as Texture2D if at!="" else null
