class_name OwnPicture
extends Object
## Pictures the owner makes himself (docs/realism/OWN_PICTURES.md). Drop NAME.png, .webp or .jpg into this folder and it is used
## in place of the plain stand-in; a .png wins over the .jpg that stands in for it.
const FOLDER: String = "res://assets/realism/pictures/"

static func path(name: String) -> String:
	for ending: String in [".png",".webp",".jpg"]: if ResourceLoader.exists(FOLDER+name+ending): return FOLDER+name+ending
	return ""

static func get_picture(name: String) -> Texture2D:
	var at: String = path(name); return load(at) as Texture2D if at!="" else null
