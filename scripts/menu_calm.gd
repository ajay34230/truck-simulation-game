class_name MenuCalm
extends CanvasLayer
## Rest for the phone while a menu covers the screen: the 3D world is not drawn and does not work, a still picture stands behind
## the menu, and the screen is only drawn again when something on it changes. "" = driving, "picture" = main menu,
## "frame" = the last view of the trip, "garage" = the truck alone in front of a still picture of the desert road.
const WALL_AT: float = 420.0 # m behind the garage truck stands the picture
var state: String = ""
var _game: Node
var _picture: TextureRect
var _shade: ColorRect
var _wait: bool = false # one frame without menu is being taken as the picture
var _wall: MeshInstance3D

func setup(game: Node) -> void:
	_game = game; name = "MenuCalm"; layer = 1; process_mode = Node.PROCESS_MODE_ALWAYS
	_picture = TextureRect.new(); _picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; _picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED; _picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_picture); _picture.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_shade = ColorRect.new(); _shade.color = Color(0.03,0.05,0.06,0.35); _shade.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(_shade); _shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hide()

func wanted() -> String:
	var g: Node = _game
	if g.delivery_phase=="menu": return "garage" if g.menu_page in ["garage","truck_garage"] and not g.is_settings_open else "picture"
	if g.service.holds() or g._graphics_trial>0.0 or g.menu_page=="graphics": return ""
	return "frame" if g.paused or g.is_settings_open or g.delivery_phase=="complete" else ""

func step() -> void:
	var want: String = wanted()
	if want==state: return
	if want=="frame" and not _game.headless:
		if _wait: return
		# The picture is taken from one frame without the menu.
		_wait = true; _covers(false); RenderingServer.frame_post_draw.connect(_take,CONNECT_ONE_SHOT); return
	_enter(want)

func _covers(on: bool) -> void: _game.front.visible = on; _game.settings_ui.visible = on; if is_instance_valid(_game.ui): _game.ui.visible = on and not _game.paused and _game.delivery_phase in ["pickup","drive","quick"] and not _game.is_settings_open

func _take() -> void:
	_wait = false
	var image: Image = get_viewport().get_texture().get_image()
	if image!=null and image.get_width()>1280: image.resize(1280,1280*image.get_height()/image.get_width(),Image.INTERPOLATE_BILINEAR)
	_covers(true)
	if wanted()!="frame": return
	if image!=null: _picture.texture = ImageTexture.create_from_image(image)
	_enter("frame")

func _enter(want: String) -> void:
	state = want; var g: Node = _game; var still: bool = want in ["picture","frame"]
	get_viewport().disable_3d = still
	visible = still; _shade.visible = want=="frame"
	if want in ["","garage"]: _picture.texture = null # big pictures leave memory while driving
	if is_instance_valid(_wall) and want!="garage": (_wall.material_override as StandardMaterial3D).albedo_texture = null
	if want=="picture": _picture.texture = OwnPicture.get_picture("menu_background")
	if want=="garage": fit_garage()
	for part: Node in [g.world,g.traffic,g.life,g.weather,g.happenings]:
		if is_instance_valid(part): part.process_mode = Node.PROCESS_MODE_DISABLED if want!="" else Node.PROCESS_MODE_INHERIT
	for part: Node in [g.world,g.traffic,g.life,g.happenings]: if is_instance_valid(part) and "visible" in part: part.visible = want!="garage"
	if is_instance_valid(g.weather) and is_instance_valid(g.weather.get("_cloud")) and want=="garage": g.weather._cloud.visible = false
	if is_instance_valid(_wall): _wall.visible = want=="garage"
	if not g.headless: OS.low_processor_usage_mode = want!=""; OS.low_processor_usage_mode_sleep_usec = 12000
	g.apply_fps()

## Driving keeps the chosen frame rate; a menu may move as smoothly as the phone can, because it is only drawn on change.
func fps(chosen: int) -> int: return maxi(60,chosen) if state!="" and not _game.headless else chosen

## The picture of the empty road was taken with the garage's own camera, so the truck stands on it.
func fit_garage() -> void:
	if state!="garage": return
	var t: Node = _game.truck; var size: int = 3 if t.trailer!=null else clampi(int(t.frame),0,2); var cam: Camera3D = _game.camera
	if _wall==null:
		_wall = MeshInstance3D.new(); _wall.name = "GaragePicture"; _wall.mesh = QuadMesh.new(); var look := StandardMaterial3D.new(); look.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; look.disable_fog = true
		_wall.material_override = look; _wall.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; cam.add_child(_wall); _wall.position = Vector3(0,0,-WALL_AT)
	var picture: Texture2D = OwnPicture.get_picture("garage_%d" % size); (_wall.material_override as StandardMaterial3D).albedo_texture = picture
	# As tall as the view; wider or narrower screens see more or less of its sides.
	var high: float = 2.0*WALL_AT*tan(deg_to_rad(cam.fov)*0.5); (_wall.mesh as QuadMesh).size = Vector2(high*float(picture.get_width())/float(picture.get_height()),high) if picture!=null else Vector2(high*3.0,high)
