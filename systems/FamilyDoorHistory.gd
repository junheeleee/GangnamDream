extends RefCounted
## The visit, Wednesday's call, the journey and opening the door are distinct
## facts. Only the first two can share the same week. The final phone call and
## the notebook are both in December. Old saves have none of these stamps.
const VISIT := "arc_34_parents_visit"
const TRAVEL := "arc_father_03_hospital"
const WARD := "arc_father_04_visit"
const PHONE := "arc_father_05_after_visit"
const CLOSE := "arc_year2_close"
const ORDER := [VISIT, TRAVEL, WARD, PHONE, CLOSE]
const COUNTS := [2, 4, 4, 2, 3]
const HOMES := ["goshiwon_room", "apartment", "gangnam_apartment"]
const BITS := {VISIT:["told", "scarf"], TRAVEL:["contact", "fare"], WARD:[], PHONE:[], CLOSE:["greet"]}


static func _index(value: Variant, size: int) -> bool:
	return typeof(value) in [TYPE_INT, TYPE_FLOAT] and is_finite(value) \
		and value >= 0 and value < size and value == int(value)


static func valid_start(id: String, stamp: Variant) -> bool:
	if not BITS.has(id) or not stamp is Dictionary or stamp.get("home") not in HOMES:
		return false
	if stamp.size() != BITS[id].size() + 1:
		return false
	for bit in BITS[id]:
		if not stamp.get(bit) is bool:
			return false
	return true


static func valid_record(id: String, at: int, answer: int, stamp: Variant) -> bool:
	var i := ORDER.find(id)
	if i < 0 or answer < 0 or answer >= COUNTS[i] or not stamp is Dictionary:
		return false
	if id == WARD:
		if at not in [91, 92]:
			return false
		# A response at the vending machine exists only after entering.
		if answer != 3:
			if not _index(stamp.get("mother"), 2):
				return false
			stamp = stamp.duplicate()
			stamp.erase("mother")
	elif at != (89 if i < 2 else 96):
		return false
	return valid_start(id, stamp) and not (id == TRAVEL and answer == 3 and not stamp.contact)


# JSON reloads integer answers as floats. Normalize only after validation.
static func saved(stamp: Dictionary) -> Dictionary:
	var copy := stamp.duplicate()
	if stamp.has("mother"):
		copy["mother"] = int(stamp.mother)
	return copy


static func due(id: String, prior: Dictionary) -> int:
	match id:
		VISIT, TRAVEL:
			return 89
		WARD:
			if prior.has(TRAVEL):
				return 92 if prior[TRAVEL].choice_index == 2 else 91
		PHONE, CLOSE:
			return 96
	return -1


# Accept one matching row in each source. A paid answer can still be open on
# its result page with no read receipt yet. The log is allowed to age out.
static func _collect(rows: Array, week: String, found: Dictionary) -> bool:
	for row in rows:
		if not row is Dictionary:
			return false
		var id: Variant = row.get("event_id")
		if id not in ORDER:
			if row.has("family_door"):
				return false
			continue
		if not row.has("family_door"):
			if found.has(id):
				return false
			found[id] = null
			continue
		if found.has(id) or not _index(row.get("turn"), 241) or not _index(row.get("choice_index"), 4):
			return false
		var at := int(row.turn)
		var answer := int(row.choice_index)
		if (week != "" and (week != str(at) or row.get("expression") != false)) \
				or not valid_record(id, at, answer, row.family_door):
			return false
		found[id] = {"turn":at, "choice_index":answer, "family_door":saved(row.family_door)}
	return true


# {} means a legacy route or no visit yet. null means inconsistent evidence.
static func read(receipts: Dictionary, log: Array) -> Variant:
	var closed := {}
	var applied := {}
	for week in receipts:
		if not receipts[week] is Array or not _collect(receipts[week], str(week), closed):
			return null
	if not _collect(log, "", applied):
		return null
	var prior := {}
	var legacy := false
	for id in ORDER:
		if closed.has(id) and applied.has(id) and closed[id] != applied[id]:
			return null
		var row: Variant = closed.get(id, applied.get(id))
		if row == null:
			legacy = legacy or closed.has(id) or applied.has(id)
			continue
		if ORDER[prior.size()] != id or due(id, prior) != row.turn:
			return null
		# An applied-but-unread choice can only be the very last one.
		if not prior.is_empty() and not closed.has(ORDER[prior.size() - 1]):
			return null
		prior[id] = row
	return null if legacy and not prior.is_empty() else prior


static func before(id: String, history: Dictionary) -> Dictionary:
	var older := {}
	for other in ORDER:
		if id == other or not history.has(other):
			break
		older[other] = history[other]
	return older
