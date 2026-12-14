extends Control
## Extra seats share the main portrait's material and time axis. A line refers
## to a source paragraph, never a wrapped page or a substring of dialogue.
const LISTENING := Color(0.82, 0.82, 0.84)
var seats: Array[TextureRect] = []
var occupants: Array[String] = []
var _focus_tween: Tween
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


func clear(primary: TextureRect) -> void:
	if _focus_tween and _focus_tween.is_valid():
		_focus_tween.kill()
	_focus_key = ""
	primary.self_modulate = Color.WHITE
	occupants.clear()
	for seat in seats:
		seat.hide()
		seat.texture = null
		seat.self_modulate = Color.WHITE


func present(primary: TextureRect, primary_id: String, guests: Array, speaker: String,
		turn: int, immediate: bool) -> void:
	var previous := occupants.duplicate()
	occupants.clear()
	for i in seats.size():
		var seat := seats[i]
		if i >= guests.size():
			seat.hide()
			seat.texture = null
			continue
		var id := str(guests[i])
		var path := ImageRegistry.get_portrait_for_turn(id, turn)
		if path.is_empty():
			seat.hide()
			seat.texture = null
			continue
		occupants.append(id)
		if not seat.texture or seat.texture.resource_path != path:
			seat.texture = ImageRegistry.load_texture(path)
		seat.material = primary.material
		seat.modulate = primary.modulate
		# At the three-seat table, keep a clear gap between both faces and
		# the established right-hand portrait, including the choice rail.
		var width := 374.0 if guests.size() == 2 else 402.0
		var x := 36.0 + i * 396.0
		seat.set_anchors_preset(PRESET_BOTTOM_LEFT)
		seat.offset_left = x
		seat.offset_right = x + width
		seat.offset_top = -690.0
		seat.offset_bottom = -40.0
		seat.show()
	var key := str([primary_id, occupants, speaker])
	if key == _focus_key and not immediate:
		return
	var changing_focus := not _focus_key.is_empty()
	_focus_key = key
	if _focus_tween and _focus_tween.is_valid():
		_focus_tween.kill()
	var ease := not immediate and previous == occupants and not primary_id.is_empty() and changing_focus
	if ease:
		_focus_tween = create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	_tone(primary, primary_id, speaker, ease)
	for i in guests.size():
		_tone(seats[i], str(guests[i]), speaker, ease)


func _tone(face: TextureRect, id: String, speaker: String, ease: bool) -> void:
	var active := speaker.is_empty() or id == speaker or id.begins_with(speaker + "_")
	var tone := Color.WHITE if active else LISTENING
	if ease:
		_focus_tween.tween_property(face, "self_modulate", tone, 0.16)
	else:
		face.self_modulate = tone
