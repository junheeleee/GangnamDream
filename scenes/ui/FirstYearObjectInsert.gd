extends TextureRect

const HALLWAY_MEETING := "arc_intro_04_hyunsu"
const CALCULATOR := "arc_sangchul_01_measure"
const QUESTION := "arc_sangchul_01_answer"
const BROKER := "arc_sangchul_01_meet"
const CLERK := "arc_daeun_01_meet"
const CUPS := preload("res://assets/interaction/sangchul_cups.jpg")
const TAG := preload("res://assets/interaction/daeun_offer_tag.jpg")
const SCAN := preload("res://assets/interaction/daeun_scan.jpg")

var scan_timer: Timer

func _ready() -> void:
	scan_timer = Timer.new()
	scan_timer.one_shot = true
	scan_timer.timeout.connect(_finish_scan)
	add_child(scan_timer)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED

func present(event_id: String, paragraph: int, result: bool) -> void:
	if event_id == BROKER and not result and paragraph == 4:
		texture = CUPS
	elif event_id == CLERK and not result and paragraph in [1, 2]:
		texture = TAG
	elif not (event_id == CLERK and result and paragraph == 0 and texture == SCAN):
		texture = null

func scan() -> void:
	texture = SCAN
	scan_timer.start(0.9)

func _finish_scan() -> void:
	if texture == SCAN:
		texture = null
