class_name RoadSign
extends Node3D
## Every written board of the world. The words are measured and always fit inside the margins: first one line, then two or three,
## and only then smaller. The owner's pictures (docs/realism/OWN_PICTURES.md) replace the plain faces by name.
## Zero point: middle of the board; +Z looks at the reader.

const Kit = preload("res://scripts/menu_kit.gd")
const MARGIN: float = 0.09 # of the board's height, free on every side beside the border
const SIZE: int = 96 # px of the letters before they are scaled
## kind -> [picture, plate, border, words, both sides, tallest letters in m]
const KINDS := {
	"direction":["sign_direction_green",Color("#14573a"),Color("#e6e6df"),Color("#f7f7f2"),false,0.52],
	"tunnel":["",Color("#1b4f8f"),Color("#e6e6df"),Color("#f7f7f2"),false,1.15],
	"place":["sign_place_name",Color("#e9e6da"),Color("#1c1c1a"),Color("#171715"),true,0.46],
	"stone":["sign_km_stone",Color("#e4e0d2"),Color("#d9a915"),Color("#171715"),true,0.34],
}
var kind: String
var size: Vector2
var words: Array # lines, each [before, text to translate, after]
var _labels: Array[Label3D] = []

## legs: x of the posts, foot: m from the middle of the board down to the ground.
static func make(p_kind: String, p_size: Vector2, p_words: Array, legs: Array = [], foot: float = 0.0, reach: float = 300.0) -> RoadSign:
	var it := RoadSign.new(); it.kind = p_kind; it.size = p_size; it.words = p_words; it.name = "Sign"; it.add_to_group("road_signs")
	var row: Array = KINDS[p_kind]; var body := MeshInstance3D.new(); body.name = "Board"; body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; body.visibility_range_end = reach
	body.mesh = _stone(p_size,foot) if p_kind=="stone" else RealModels.sign_board(p_size,legs,foot,row[1],row[2],bool(row[4])); it.add_child(body)
	var own: Texture2D = OwnPicture.get_picture(str(row[0])) if str(row[0])!="" else null
	var front: float = 0.111 if p_kind=="stone" else 0.051
	for turn in (2 if row[4] else 1):
		if own!=null:
			var face := MeshInstance3D.new(); face.mesh = _face(p_size,own,p_kind=="stone"); face.rotation.y = PI*float(turn); face.position = face.basis.z*front; face.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; face.visibility_range_end = reach; it.add_child(face)
		var label := Label3D.new(); label.font = _letters(); label.font_size = SIZE; label.outline_size = 0; label.modulate = row[3]; label.shaded = true; label.double_sided = false
		label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED; label.line_spacing = 0.0; label.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		label.rotation.y = PI*float(turn); label.position = label.basis.z*(front+0.012)+Vector3.UP*it._middle().y; label.visibility_range_end = minf(reach,170.0); it.add_child(label); it._labels.append(label)
	it.write()
	return it

func _notification(what: int) -> void:
	if what==NOTIFICATION_TRANSLATION_CHANGED: write()

## Where words may stand: middle (x, y) and size.
func _middle() -> Vector2: # a stone is written above the rail in front of it
	return Vector2(0,size.y*0.02) if kind=="stone" else Vector2.ZERO
func room() -> Vector2:
	if kind=="stone": return Vector2(size.x*0.84,size.y*0.34)
	return size-Vector2.ONE*(0.12+2.0*MARGIN*size.y)

func write() -> void:
	if _labels.is_empty(): return
	var lines: PackedStringArray = []
	for w: Array in words: lines.append(str(w[0])+Kit.t(str(w[1]))+str(w[2]))
	var fit: Dictionary = fit_words(lines,room(),float(KINDS[kind][5]))
	for label: Label3D in _labels: label.text = fit.text; label.pixel_size = fit.pixel

## The biggest way to write these lines in that room. A single line may break at its spaces into two or three.
static func fit_words(lines: PackedStringArray, room_size: Vector2, tallest: float) -> Dictionary:
	var ways: Array[String] = ["\n".join(lines)]
	if lines.size()==1:
		var parts: PackedStringArray = lines[0].split(" ",false)
		for a in range(1,parts.size()):
			ways.append(" ".join(parts.slice(0,a))+"\n"+" ".join(parts.slice(a)))
			for b in range(a+1,parts.size()): ways.append(" ".join(parts.slice(0,a))+"\n"+" ".join(parts.slice(a,b))+"\n"+" ".join(parts.slice(b)))
	var best: Dictionary = {"text":ways[0],"pixel":0.0,"size":Vector2.ZERO}
	for way: String in ways:
		var need: Vector2 = measure(way)
		var pixel: float = minf(minf(room_size.x/maxf(need.x,1.0),room_size.y/maxf(need.y,1.0)),tallest/float(SIZE))
		if pixel>float(best.pixel)*1.05: best = {"text":way,"pixel":pixel,"size":need*pixel}
	return best

static func measure(text: String) -> Vector2: return _letters().get_multiline_string_size(text,HORIZONTAL_ALIGNMENT_CENTER,-1,SIZE)

static var _bold: FontVariation
static func _letters() -> Font:
	if _bold==null: _bold = FontVariation.new(); _bold.base_font = ThemeDB.fallback_font; _bold.variation_embolden = 0.55
	return _bold

## A white stone with a yellow head, narrower towards the top.
static func _stone(full: Vector2, foot: float) -> ArrayMesh:
	var white: Color = KINDS.stone[1]; var yellow: Color = KINDS.stone[2]; var y0: float = -foot; var h: float = full.y; var top: float = h*0.5; var list: Array = []
	list.append([Vector3(full.x,foot+top-h*0.30,0.22),Vector3(0,(y0+top-h*0.30)*0.5,0),white,RealModels.CONCRETE,2])
	var from: float = top-h*0.30
	for step: Array in [[1.0,0.13],[0.95,0.06],[0.84,0.05],[0.64,0.04],[0.36,0.02]]:
		list.append([Vector3(full.x*float(step[0]),h*float(step[1]),0.22),Vector3(0,from+h*float(step[1])*0.5,0),yellow,RealModels.CONCRETE,2]); from += h*float(step[1])
	return RealModels.blocks("stone%s%.1f"%[full,foot],list)

## The owner's picture on a board of any shape: the border and the corners keep their size, only the middle stretches.
static func _face(full: Vector2, picture: Texture2D, whole: bool) -> ArrayMesh:
	var u: float = 0.0 if whole else 0.12*float(picture.get_height())/float(picture.get_width()); var v: float = 0.0 if whole else 0.12; var edge: float = 0.0 if whole else 0.12*full.y
	var xs: Array[float] = [-full.x*0.5,-full.x*0.5+edge,full.x*0.5-edge,full.x*0.5]; var ys: Array[float] = [full.y*0.5,full.y*0.5-edge,-full.y*0.5+edge,-full.y*0.5]
	var us: Array[float] = [0.0,u,1.0-u,1.0]; var vs: Array[float] = [0.0,v,1.0-v,1.0]
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in 4:
		for i in 4: st.set_normal(Vector3.BACK); st.set_uv(Vector2(us[i],vs[j])); st.add_vertex(Vector3(xs[i],ys[j],0))
	for j in 3:
		for i in 3:
			var n: int = j*4+i
			if not (is_equal_approx(xs[i],xs[i+1]) or is_equal_approx(ys[j],ys[j+1])):
				for k: int in [n,n+1,n+5,n,n+5,n+4]: st.add_index(k)
	st.set_material(_picture_stuff(picture,whole)); return st.commit()

static func _picture_stuff(picture: Texture2D, cut: bool) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new(); mat.albedo_texture = picture; mat.roughness = 0.55; mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	if cut: mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR; mat.alpha_scissor_threshold = 0.5
	return mat

## Small signs from the owner's 2 by 2 sheets: name -> [sheet, column, row]. Without his picture there is no sign.
const SMALL := {
	"curve left":["sign_warning_set",0,0],"curve right":["sign_warning_set",1,0],"steep":["sign_warning_set",0,1],"narrow":["sign_warning_set",1,1],
	"cattle":["sign_warning_set_2",0,0],"school":["sign_warning_set_2",1,0],"breaker":["sign_warning_set_2",0,1],"rocks":["sign_warning_set_2",1,1],
	"40":["sign_rules_set",0,0],"60":["sign_rules_set",1,0],"80":["sign_rules_set",0,1],"no horn":["sign_rules_set",1,1],
}
static func small(what: String, foot: float = 2.1, wide: float = 0.95) -> Node3D:
	var row: Array = SMALL[what]; var sheet: Texture2D = OwnPicture.get_picture(str(row[0]))
	if sheet==null: return null
	var it := Node3D.new(); it.name = "SmallSign"; it.set_meta("sign",what)
	var post := MeshInstance3D.new(); post.mesh = RealModels.blocks("post%.1f"%foot,[[Vector3(0.07,foot+wide*0.42,0.07),Vector3(0,-foot*0.5+wide*0.21,-0.05),Color("#a9adab"),RealModels.STEEL,2]])
	post.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; post.visibility_range_end = 180.0; it.add_child(post)
	var plate := MeshInstance3D.new(); var quad := QuadMesh.new(); quad.size = Vector2.ONE*wide; plate.mesh = quad; plate.position.z = 0.0; plate.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; plate.visibility_range_end = 220.0
	var mat: StandardMaterial3D = _picture_stuff(sheet,true); mat.uv1_scale = Vector3(0.5,0.5,1); mat.uv1_offset = Vector3(0.5*float(row[1]),0.5*float(row[2]),0); mat.texture_repeat = false; plate.material_override = mat; it.add_child(plate)
	return it
