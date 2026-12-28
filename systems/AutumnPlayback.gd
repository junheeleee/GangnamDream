extends RefCounted

# This state belongs to a single StoryMode instance, never to the save.
# The text cursor is the authority, including when a sentence wraps to another page.
var _source := ""
var _voice: AudioStreamPlayer
var _remaining := 0.0
var _cue := ""
var _show_insert := false
var _ambient := ""

func _finish_preview(frame) -> void:
	if _remaining > 0.0:
		_remaining = 0.0
		frame._text_panel.show()
		frame._sync_dialogue_band_speaker()

func reset(frame) -> void:
	_finish_preview(frame)
	if is_instance_valid(_voice):
		_voice.stop()
	_source = ""
	_cue = ""
	_show_insert = false
	_ambient = ""

func prepare(frame, section: Array, shot: Dictionary) -> void:
	var key := "%s/%d" % [section[0],section[1]]
	if key != _source:
		_finish_preview(frame)
		if is_instance_valid(_voice):
			_voice.stop()
		_source = key
		_cue = ""
		match shot.detail:
			"slides":
				_cue = "slides_walk" if int(section[1]) == 4 else "slides_turn"
			"approaching_slides":
				_cue = "slides_run"
			"pen":
				_cue = "pen_ballpoint"
		_show_insert = shot.reveal
	if _ambient != shot.ambience:
		_ambient = shot.ambience
		BGMPlayer.set_ambience(_ambient)

func enter(frame, live: bool) -> void:
	_finish_preview(frame)
	var fresh: bool = live and not frame._read_only_replay and not frame._advance_hold_active \
		and frame._pending_restore_context.is_empty() and not frame._showing_choices
	if fresh and not _cue.is_empty():
		if not is_instance_valid(_voice):
			_voice = AudioStreamPlayer.new()
			frame.add_child(_voice)
		AudioManager.play_on(_voice, _cue, -7.0 if _cue == "pen_ballpoint" else -1.0)
	if fresh and _show_insert and not frame._living_reduced_motion():
		_remaining = 0.85
		frame._text_panel.hide()
		frame._name_panel.hide()
		frame._communication_badge.hide()
	_cue = ""
	_show_insert = false

# Called only after StoryMode's modal and transition gates. No independent timer
# can reveal a future paragraph after a restore, a fast advance or a scene change.
func tick(frame, delta: float) -> bool:
	if _remaining <= 0.0:
		return false
	if delta >= _remaining or frame._living_reduced_motion() or frame._advance_hold_active:
		_finish_preview(frame)
	else:
		_remaining -= delta
	return true
