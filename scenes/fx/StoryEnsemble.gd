extends Control
## Extra seats share the main portrait's material and time axis. A line refers
## to a source paragraph, never a wrapped page or a substring of dialogue.
const LISTENING := Color(0.88, 0.88, 0.90)
var seats: Array[TextureRect] = []
var occupants: Array[String] = []
var _focus_tween: Tween
var _exit_tween: Tween
var _focus_key := ""


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	for i in 2:
		var seat := TextureRect.new()
		seat.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		seat.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		seat.mouse_filter = MOUSE_FILTER_IGNORE
		seat.hide()
		add_child(seat)
		seats.append(seat)



# The script supplies every speaker (including silent prose). Only segment
# reviewed exchanges. Mods with different typography fall back to one block.
static func parts(text: String, voices: Array) -> Array:
	if voices.is_empty():
		return [text]
	var quoted := RegEx.create_from_string('“[^”]+”|"[^"]+"|「[^」]+」')
	var segments := []
	var start := 0
	for match_ in quoted.search_all(text):
		var prefix: String = text.substr(start, match_.get_start() - start).strip_edges()
		if not prefix.is_empty():
			segments.append(prefix)
		segments.append(match_.get_string())
		start = match_.get_end()
	var tail := text.substr(start).strip_edges()
	if not tail.is_empty():
		segments.append(tail)
	if segments.size() != voices.size():
		return [text]
	for i in voices.size():
		if (segments[i][0] in ['“', '"', '「']) != (voices[i] != ""):
			return [text]
	return segments


func _stop_focus() -> void:
	if _focus_tween and _focus_tween.is_valid():
		_focus_tween.kill()
	_focus_tween = null
	if _exit_tween and _exit_tween.is_valid():
		_exit_tween.kill()
	_exit_tween = null


func clear(primary: TextureRect) -> void:
	_stop_focus()
	_focus_key = ""
	primary.self_modulate = Color.WHITE
	primary.scale = Vector2.ONE
	occupants.clear()
	for seat in seats:
		seat.hide()
		seat.texture = null
		seat.self_modulate = Color.WHITE
		seat.scale = Vector2.ONE


func present(primary: TextureRect, primary_id: String, guests: Array, speaker: String,
		turn: int, immediate: bool, framing := "") -> void:
	var previous := occupants.duplicate()
	occupants.clear()
	for i in seats.size():
		var seat := seats[i]
		var id := str(guests[i]) if i < guests.size() else ""
		var path := ImageRegistry.get_portrait_for_turn(id, turn) if id != "" else ""
		if path.is_empty():
			seat.hide()
			seat.texture = null
			continue
		occupants.append(id)
		if not seat.texture or seat.texture.resource_path != path:
			seat.texture = ImageRegistry.load_texture(path)
		seat.material = primary.material
		seat.modulate = primary.modulate
		seat.show()
	var key := str([primary_id, occupants, speaker, framing])
	if key == _focus_key and not immediate:
		return
	var ease := not immediate and not _focus_key.is_empty() and not primary_id.is_empty()
	_focus_key = key
	_stop_focus()
	if ease:
		_focus_tween = create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	# Move the camera by scaling uniformly about the face. The parent's
	# breath, choice rail and remote inset retain their own transforms.
	# Let the listener settle back on the player's reply. Keep silent
	# narration still, and never animate an inset or a held advance.
	var zoom := 1.0
	if not immediate and not speaker.is_empty() and not primary_id.is_empty():
		zoom = 1.014 if _speaking(primary_id, speaker) else 0.989
	if framing == "close":
		zoom = 1.048
	elif framing == "near":
		zoom = 1.025
	elif framing == "apart":
		zoom = 0.976
	primary.pivot_offset = primary.size * Vector2(0.5, 0.04 if zoom > 1.1 else 0.22)
	_set_pose(primary, "scale", Vector2.ONE * zoom, ease)
	_tone(primary, primary_id, speaker, ease)
	for i in guests.size():
		var seat := seats[i]
		if not seat.visible:
			continue
		var id := str(guests[i])
		var entering: bool = i >= previous.size() or previous[i] != id
		var pair := guests.size() == 2
		var width := 374.0 if pair else 402.0
		var x := 36.0 + i * 396.0
		if not pair:
			x += 62.0 if framing == "near" else (-20.0 if framing == "apart" else 0.0)
		# The work jacket now includes both elbows at the same crop as the
		# other portraits. Keep the waist behind the dialogue panel.
		var top := -690.0 - (24.0 if pair else 0.0)
		seat.set_anchors_preset(PRESET_BOTTOM_LEFT)
		seat.size = Vector2(width, 650)
		seat.pivot_offset = seat.size * Vector2(0.5, 0.34)
		seat.scale = Vector2.ONE
		if entering and ease:
			seat.self_modulate = Color(0.68, 0.68, 0.70)
			seat.position = Vector2(x - 9.0, size.y + top)
		_set_pose(seat, "position", Vector2(x, size.y + top), ease)
		_tone(seat, id, speaker, ease)


func _set_pose(face: TextureRect, property: String, target: Variant, ease: bool) -> void:
	if ease:
		_focus_tween.tween_property(face, property, target, 0.28 if property == "scale" else 0.20)
	else:
		face.set(property, target)


func _speaking(id: String, speaker: String) -> bool:
	return id == speaker or id.begins_with(speaker + "_")


func _tone(face: TextureRect, id: String, speaker: String, ease: bool) -> void:
	var active := speaker.is_empty() or _speaking(id, speaker)
	_set_pose(face, "self_modulate", Color.WHITE if active else LISTENING, ease)


# Keep guests opaque while they settle back at the end of narration.
# A page turn or insert always removes the seat immediately.
func farewell() -> void:
	if occupants.is_empty() or (_exit_tween and _exit_tween.is_valid()):
		return
	_exit_tween = create_tween().set_parallel()
	for seat in seats:
		if seat.visible:
			_exit_tween.tween_property(seat, "self_modulate", Color(0.90, 0.90, 0.92), 0.26).set_delay(0.2)
