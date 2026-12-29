extends RefCounted
# Retain the existing choices' effects, relationship flags and follow-ups.
# Apply only to new episodes. Historical indices do not describe the new menu.
const MEAL := 48000
const EXTRA_STEW := 12000
const TICKET := 53000
const TRANSFER := 300000
const FRUIT := 8000
const CONFESSION_WEEK := 112

static func _cost(source: Dictionary, amount: int, optional: bool) -> Dictionary:
	var result := source.duplicate(true)
	if amount > 0:
		result.cash_purpose = "family_medical"
		result.effects.money = -amount
		if optional:
			result.get_or_add("conditions", {})["min_money"] = amount
	return result

static func meal(previous: Array) -> Array:
	return [_cost(previous[1], MEAL, false), _cost(previous[0], MEAL + EXTRA_STEW, false)]

static func travel(previous: Array, contact: bool) -> Array:
	var result := [_cost(previous[0], TICKET, true), previous[1].duplicate(true), _cost(previous[2], TRANSFER, true)]
	if contact:
		result.append(previous[3].duplicate(true))
	return result

static func door(previous: Array, sent: bool) -> Array:
	# The transfer is on Wednesday. Its ticket belongs to the later Saturday.
	# A bag is bought once, before either entering or turning back.
	var result := []
	for choice in previous:
		result.append(_cost(choice, FRUIT + (TICKET if sent else 0), false))
	return result

static func father(previous: Array, entered: bool, week: int) -> Array:
	var result := []
	for choice in previous:
		if entered:
			var follow: Dictionary = choice.duplicate(true)
			follow.deferred_delay = CONFESSION_WEEK - week
			result.append(follow)
		else:
			# Never convert a word through the door into reconciliation.
			result.append({"flags":["arc_father_05_seen"], "effects":{}})
	return result
