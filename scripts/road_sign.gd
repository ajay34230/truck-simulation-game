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
	if p_kind=="tunnel": # no picture of its own: smooth paint inside the border instead of the rough plate
		var paint := MeshInstance3D.new(); var flat := QuadMesh.new(); flat.size = p_size-Vector2.ONE*0.12; paint.mesh = flat; paint.material_override = _smooth(row[1]); paint.position.z = front+0.006; paint.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; paint.visibility_range_end = reach; it.add_child(paint)
	for turn in (2 if row[4] else 1):
		if own!=null:
			var face := MeshInstance3D.new(); face.mesh = _face(p_size,own,p_kind=="stone"); face.material_override = OwnPicture.material(str(row[0])); face.rotation.y = PI*float(turn); face.position = face.basis.z*front; face.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; face.visibility_range_end = reach; it.add_child(face)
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

static var _paints: Dictionary = {}
static func _smooth(c: Color) -> StandardMaterial3D:
	if not _paints.has(c): _paints[c] = StandardMaterial3D.new(); _paints[c].albedo_color = c; _paints[c].roughness = 0.45
	return _paints[c]

static var _bold: FontVariation
static func _letters() -> Font:
	if _bold==null: _bold = FontVariation.new(); _bold.base_font = ThemeDB.fallback_font; _bold.variation_embolden = 0.55
	return _bold

## A white stone with a yellow head, narrower towards the top.
static func _stone(full: Vector2, foot: float) -> ArrayMesh:
	var white: Color = KINDS.stone[1]; var yellow: Color = KINDS.stone[2]; var y0: float = -foot; var h: float = full.y; var top: float = h*0.5; var list: Array = []
	list.append([Vector3(full.x,foot+top-h*0.30,0.22),Vector3(0,(y0+top-h*0.30)*0.5,0),white,RealModels.CONCRETE,2])
	var from: float = top-h*0.30; list.append([Vector3(full.x,h*0.12,0.22),Vector3(0,from+h*0.06,0),yellow,RealModels.CONCRETE,2]); from += h*0.12
	for k in 12: # a round head in thin layers that never stick out beside the painted face
		var high: float = h*0.18/12.0; var wide: float = full.x*sqrt(maxf(0.0,1.0-pow((float(k)+1.0)/12.3,2.0)))
		list.append([Vector3(wide,high,0.22),Vector3(0,from+high*0.5,0),yellow,RealModels.CONCRETE,1]); from += high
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
	return st.commit()

## The sheet is not used up to the edge of a cell, or the neighbour would show; above the round ones lies a red rest of another sign.
## Small signs on the owner's shared sheet sign_small, 4 beside each other in 3 rows (tools/make_own_pictures.py). Without it there is no sign.
const SMALL := ["curve left","curve right","steep","narrow","cattle","school","breaker","rocks","40","60","80","no horn"]
static func small(what: String, foot: float = 2.1, wide: float = 0.95) -> Node3D:
	var cell: int = SMALL.find(what); var sheet: Texture2D = OwnPicture.get_picture("sign_small")
	if sheet==null or cell<0: return null
	var it := Node3D.new(); it.name = "SmallSign"; it.set_meta("sign",what); it.add_to_group("small_signs")
	var post := MeshInstance3D.new(); post.mesh = RealModels.blocks("post%.1f_%.2f"%[foot,wide],[[Vector3(0.07,foot+wide*0.24,0.07),Vector3(0,-foot*0.5+wide*0.12,-0.05),Color("#a9adab"),RealModels.STEEL,2]])
	post.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; post.visibility_range_end = 180.0; it.add_child(post)
	var plate := MeshInstance3D.new(); plate.mesh = _plate(cell,wide); plate.material_override = OwnPicture.material("sign_small"); plate.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; plate.visibility_range_end = 220.0; it.add_child(plate)
	var back := MeshInstance3D.new(); back.name = "Back"; back.mesh = plate.mesh; back.material_override = _bare(sheet); back.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; back.visibility_range_end = 120.0; it.add_child(back)
	return it

## Bare grey metal in the shape of the sign, for those who see it from behind.
static var _back: ShaderMaterial
static func _bare(sheet: Texture2D) -> ShaderMaterial:
	if _back==null:
		_back = ShaderMaterial.new(); _back.shader = Shader.new(); _back.shader.code = "shader_type spatial; render_mode cull_front; uniform sampler2D sheet : filter_linear_mipmap; void fragment() { if (texture(sheet, UV).a < 0.5) discard; ALBEDO = vec3(0.34, 0.36, 0.36); ROUGHNESS = 0.6; }"
		_back.set_shader_parameter("sheet",sheet)
	return _back

static var _plates: Dictionary = {}
static func _plate(cell: int, wide: float) -> ArrayMesh:
	var key := Vector2(cell,wide)
	if not _plates.has(key):
		var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for q: Vector2 in [Vector2(0,0),Vector2(1,0),Vector2(1,1),Vector2(0,1)]: st.set_normal(Vector3.BACK); st.set_uv((Vector2(cell%4,cell/4)+Vector2(clampf(q.x,0.02,0.98),clampf(q.y,0.062 if cell>=8 else 0.02,0.98)))/Vector2(4,3)); st.add_vertex(Vector3((q.x-0.5)*wide,(0.5-q.y)*wide,0))
		for k: int in [0,1,2,0,2,3]: st.add_index(k)
		_plates[key] = st.commit()
	return _plates[key]
