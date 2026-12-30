extends RefCounted

# This state belongs to a single StoryMode instance, never to the save.
# The text cursor is the authority, including when a sentence wraps to another page.
var _source := ""
var _voice: AudioStreamPlayer
var _remaining := 0.0
var _cue := ""
var _show_insert := false
var _ambient := ""
const CUE_DB := {"pen_ballpoint":-7.0,"phone_vibrate":-8.0,"paper_handle":-16.0,
	"chip_place":-7.0,"dice_roll":-9.0}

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
		if section[0] == "arrival" and frame._current.id == "arc_daeun_proposal_answer":
			# The cafe remains audible from the fall through the silent
			# handover. Reconstruct just the score on a mid-result load.
			var row := int(section[1])
			if row in [89,90,91]:
				BGMPlayer.enter_ambient_bed(0.0)
			elif row in [71,92] or frame._restoring_story_frame:
				BGMPlayer.restore_sequence_music(frame._current,shot.insert)
		_source = key
		_cue = ""
		match shot.detail:
			"door_latch":
				_cue = "door_latch"
			"door_pair":
				_cue = "box_land"
			"slides":
				_cue = "slides_walk" if int(section[1]) == 4 else "slides_turn"
			"approaching_slides":
				_cue = "slides_run"
			"pen":
				_cue = "pen_ballpoint"
			"phone":
				_cue = "phone_vibrate"
			"card":
				_cue = "paper_handle"
			"coin":
				_cue = "chip_place"
			"ring_box":
				_cue = "dice_roll"
		_show_insert = shot.reveal
	if _ambient != shot.ambience:
		_ambient = shot.ambience
		BGMPlayer.set_ambience(_ambient)

func enter(frame, live: bool) -> void:
	_finish_preview(frame)
	# StoryMode opens the first result page directly, without a live
	# paragraph advance. Only this one impact belongs to that entry.
	var fall: bool = _cue == "dice_roll" and frame._pending_after_result and not frame._restoring_story_frame
	var fresh: bool = (live or fall) and not frame._read_only_replay and not frame._advance_hold_active \
		and frame._pending_restore_context.is_empty() and not frame._showing_choices
	if fresh and not _cue.is_empty():
		if not is_instance_valid(_voice):
			_voice = AudioStreamPlayer.new()
			frame.add_child(_voice)
		AudioManager.play_on(_voice, _cue, CUE_DB.get(_cue,-1.0))
		if _cue == "box_land":
			_voice.volume_db -= 8.0
			var initial := _source
			frame.get_tree().create_timer(0.22).timeout.connect(func():
				if _source == initial and is_instance_valid(_voice):
					AudioManager.play_on(_voice,"box_land",-9.0))
		if fall:
			# Give the recorded tabletop tumble a lower, heavier impact.
			_voice.pitch_scale = 0.74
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
