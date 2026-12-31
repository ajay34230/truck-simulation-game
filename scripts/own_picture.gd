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

## Which painted walls and posters belong to which region (0 mountains, 1 desert, 2 city, 3 forest, 4 snow, 5 villages, 6 coast,
## 7 canyon, 8 industry, 9 tropical hills). At most five walls and three posters each, because every full-size wall takes 1.4 MB.
const WALLS := {0:["wall_paint_cement","wall_giriraj_cement","wall_neel_chai","wall_mahak_spices"], 1:["wall_kutch_motif","wall_aravali_motif","wall_dhara_water","wall_koyal_oil"],
	2:["wall_nirmal_paints","wall_prithvi_steel","wall_savera_milk","wall_giriraj_cement","wall_mahak_spices"], 3:["wall_warli_motif","wall_sona_seeds","wall_neel_chai"], 4:["wall_giriraj_cement","wall_neel_chai","wall_paint_cement"],
	5:["wall_paint_farm","wall_madhubani_motif","wall_warli_motif","wall_savera_milk","wall_sona_seeds"], 6:["wall_coastal_palm","wall_koyal_oil","wall_dhara_water","wall_nirmal_paints"], 7:["wall_aravali_motif","wall_dhara_water","wall_prithvi_steel"],
	8:["wall_prithvi_steel","wall_giriraj_cement","wall_nirmal_paints","wall_paint_cement"], 9:["wall_kolam_motif","wall_coastal_palm","wall_mahak_spices","wall_neel_chai"]}
const POSTERS := {0:["poster_pahadi_safar","poster_circus"], 1:["poster_thar_utsav","poster_fair"], 2:["poster_night_stars","poster_circus","poster_fair"], 3:["poster_pahadi_safar","poster_fair"], 4:["poster_pahadi_safar","poster_circus"],
	5:["poster_fair","poster_circus","poster_night_stars"], 6:["poster_circus","poster_night_stars"], 7:["poster_thar_utsav","poster_circus"], 8:["poster_night_stars","poster_circus"], 9:["poster_fair","poster_night_stars"]}

## The pictures of one kind ("wall_" or "poster_") for a region; a new file that no region names yet is used everywhere.
static func near(start: String, region: int) -> Array[String]:
	var table: Dictionary = WALLS if start=="wall_" else POSTERS; var out: Array[String] = []; var known: Array = []
	for list: Array in table.values(): known.append_array(list)
	for name: String in named(start): if table.get(region,[]).has(name) or not known.has(name): out.append(name)
	return out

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
