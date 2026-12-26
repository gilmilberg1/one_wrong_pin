class_name Share
extends RefCounted
## Sends one disaster through the share sheet of the phone, and only after the
## player asked for it. Nothing here goes anywhere by itself.
##
## The clips lie in the package, filmed from the same recipes by tools/film.py. The
## clip is put into Movies of this phone, because other apps can only read it there.
## Each step that fails leaves the next smaller thing: clip, picture, words.

const LINK := "https://github.com/gilmilberg1/one_wrong_pin/raw/claude/level-13-play-bk1ayp/download/OneWrongPin.apk"
## Stills are JPEG files. Their ending keeps the editor from importing them.
const CLIPS := "res://clips/%s.mp4"
const STILLS := "res://clips/%s.still"

## What was handed to the phone last, for tests: clip, still, words or nothing.
static var last := "nothing"
static var _stored := {}


static func words(title: String) -> String:
	return "One Wrong Pin: %s\n%s" % [title.to_lower(), LINK]


static func has_clip(slug: String) -> bool:
	return FileAccess.file_exists(CLIPS % slug)


## Open the share sheet. Returns clip, still, words, or nothing.
static func send(slug: String, title: String) -> String:
	last = "nothing"
	if not Engine.has_singleton("AndroidRuntime"):
		return last
	if _send_file(CLIPS % slug, "video/mp4", "Video", "Movies", title):
		last = "clip"
	elif _send_file(STILLS % slug, "image/jpeg", "Images", "Pictures", title):
		last = "still"
	elif _send_words(title):
		last = "words"
	return last


static func _activity() -> Object:
	return Engine.get_singleton("AndroidRuntime").getActivity()


static func _failed() -> bool:
	return JavaClassWrapper.get_exception() != null


static func _send_file(path: String, mime: String, kind: String, folder: String, title: String) -> bool:
	# Before Android 10 this would need a permission to write files. Not worth asking.
	if not FileAccess.file_exists(path) or int(OS.get_version().get_slice(".", 0)) < 10:
		return false
	var item: Object = _stored.get(path)
	if item == null:
		item = _store(path, mime, kind, folder)
		if item == null:
			return false
		_stored[path] = item
	var intent := _intent(mime, title)
	if intent == null:
		return false
	intent.putExtra("android.intent.extra.STREAM", item)
	if _failed():
		return false
	intent.addFlags(1)  # The receiver may read this one file.
	return _open(intent)


static func _store(path: String, mime: String, kind: String, folder: String) -> Object:
	var resolver: Object = _activity().getContentResolver()
	var values: Object = JavaClassWrapper.wrap("android.content.ContentValues").ContentValues()
	if _failed() or resolver == null or values == null:
		return null
	values.put("_display_name", "one-wrong-pin-" + path.get_file().replace("_", "-").replace(".still", ".jpg"))
	values.put("mime_type", mime)
	values.put("relative_path", folder + "/One Wrong Pin")
	var place: Object = JavaClassWrapper.wrap("android.provider.MediaStore$%s$Media" % kind).getContentUri("external_primary")
	if _failed() or place == null:
		return null
	var item: Object = resolver.insert(place, values)
	if _failed() or item == null:
		return null
	var stream: Object = resolver.openOutputStream(item)
	if _failed() or stream == null:
		return null
	stream.write(FileAccess.get_file_as_bytes(path))
	var broken := _failed()
	stream.close()
	return null if broken or _failed() else item


static func _intent(mime: String, title: String) -> Object:
	var intent: Object = JavaClassWrapper.wrap("android.content.Intent").Intent()
	if _failed() or intent == null:
		return null
	intent.setAction("android.intent.action.SEND")
	intent.setType(mime)
	intent.putExtra("android.intent.extra.TEXT", words(title))
	return null if _failed() else intent


static func _send_words(title: String) -> bool:
	var intent := _intent("text/plain", title)
	return intent != null and _open(intent)


static func _open(intent: Object) -> bool:
	var chooser: Object = JavaClassWrapper.wrap("android.content.Intent").createChooser(intent, "One Wrong Pin")
	if _failed():
		return false
	_activity().startActivity(intent if chooser == null else chooser)
	return not _failed()
