extends RefCounted
## Select only the text that can already be seen. The caller owns the chain,
## the original save's choice IDs, costs, dates and captured visit evidence.


static func supper(gosiwon: bool) -> Array:
	return ["platform", "stew", "room_memory" if gosiwon else "room_moved", "decide"]


static func room(shown: bool, gosiwon: bool) -> Array:
	if not shown:
		return ["hide_more", "hide_gate", "late", "ticket", "cold"]
	var parts := ["invite_yes", "lead", "bundle"]
	if gosiwon:
		parts.append("hall_manager")
	parts.append_array(["laundry" if gosiwon else "laundry_moved", "screw", "alone"])
	return parts


static func travel_choices(can_call: bool) -> Array:
	var options := ["train", "weekend", "transfer"]
	if can_call:
		options.append("favor")
	return options


static func travel(answer: int, can_call: bool, heard_fare: bool) -> Array:
	match answer:
		0: return ["train_wait"]
		1: return ["weekend_wait"]
		2: return ["transfer_wait"]
		3:
			if can_call:
				return ["favor_ask", "favor_reply", "fare"] if heard_fare else ["favor_ask", "favor_reply"]
	return []


static func corridor(sent_first: bool) -> Array:
	return ["fruit", "window", "lever", "back_later" if sent_first else "back", "quiet"]


static func bedside(answer: int, shown: bool, helped: bool) -> Array:
	var parts := []
	match answer:
		0: parts.append("stamp_in")
		1: parts.append_array(["promise_in", "shown" if shown else "hidden", "palm"])
		2: parts.append("cups_in")
		3: return ["outside_bag", "outside_stairs", "outside_ticket", "mother_train"]
		_: return []
	# The question about the benefactor is asked inside, before the vending machine.
	if helped:
		parts.append("benefactor")
	parts.append("machine")
	if not shown:
		parts.append("machine_hidden")
	return parts


static func mother_reply(ward: int, answer: int) -> Array:
	if ward not in [0, 1, 2] or answer not in [0, 1]:
		return []
	return ["knock_reply" if answer == 0 else "knee_reply"]


static func father_reply(answer: int, entered: bool, shown: bool, told: bool) -> Array:
	var parts := []
	if answer == 0:
		parts.append("peeled" if entered else "oranges")
	elif answer == 1:
		parts.append("checked" if shown else "tightened")
	else:
		return []
	parts.append_array(["duration", "told" if told else "short", "snow"])
	return parts


static func notebook(scarf: bool, helped: bool, can_greet: bool) -> Array:
	var list := "thanks" if helped else "thanks_no_ward"
	if not scarf:
		list = "thanks_no_scarf" if helped else "thanks_pears"
	var parts := [list, "friend"]
	if can_greet:
		parts.append("greeting")
	parts.append("stain")
	return parts
