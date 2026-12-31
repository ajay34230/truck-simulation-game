class_name OwnMusic
extends RefCounted
## The player's own songs. Chosen files are copied into the game's private folder, so they play
## without internet and without asking for the phone's storage again.

const FOLDER: String = "user://songs/"
const MOST: int = 40
const MAX_BYTES: int = 30*1024*1024
const KINDS: Array[String] = ["mp3","ogg","wav"]

static func list() -> Array[String]:
	var out: Array[String] = []
	if DirAccess.dir_exists_absolute(FOLDER):
		for file: String in DirAccess.get_files_at(FOLDER): if KINDS.has(file.get_extension()): out.append(FOLDER+file)
	return out

## A phone hands over an address without a name, so the kind is read from the file itself.
static func kind(head: PackedByteArray) -> String:
	if head.size()<12: return ""
	var start: String = head.slice(0,4).get_string_from_ascii()
	if start=="OggS": return "ogg"
	if start=="RIFF" and head.slice(8,12).get_string_from_ascii()=="WAVE": return "wav"
	if start.begins_with("ID3") or head[0]==0xFF and (head[1]&0xE0)==0xE0: return "mp3"
	return ""

## Returns how many songs were added.
static func add(paths: PackedStringArray) -> int:
	DirAccess.make_dir_recursive_absolute(FOLDER); var added: int = 0
	for path: String in paths:
		if list().size()>=MOST: break
		var from: FileAccess = FileAccess.open(path,FileAccess.READ)
		if from==null or from.get_length()>MAX_BYTES: continue
		var data: PackedByteArray = from.get_buffer(from.get_length()); from.close()
		var what: String = kind(data)
		if what.is_empty(): continue
		var name_value: String = "%s%d.%s"%[FOLDER,hash(data),what]
		if FileAccess.file_exists(name_value): continue
		var to: FileAccess = FileAccess.open(name_value,FileAccess.WRITE)
		if to==null: continue
		to.store_buffer(data); to.close()
		if load_song(name_value)==null: DirAccess.remove_absolute(name_value)
		else: added += 1
	return added

static func remove_all() -> void:
	for file: String in list(): DirAccess.remove_absolute(file)

static func load_song(path: String) -> AudioStream:
	match path.get_extension():
		"mp3": return AudioStreamMP3.load_from_file(path)
		"ogg": return AudioStreamOggVorbis.load_from_file(path)
		"wav": return AudioStreamWAV.load_from_file(path)
	return null
