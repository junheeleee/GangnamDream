extends RefCounted
## Address the source paragraph. Splitting a long line across two pages must
## not make a door open or move a caller into the room.
const NURSE := {"ko":"간호사", "en":"Nurse", "ja":"看護師", "zh-CN":"护士", "zh-TW":"護理師"}

static func caption(actor: String, player: String) -> String:
	if actor == "player":
		return LocaleManager.localize_player_name(player)
	if actor in ["father", "mother", "sangchul"]:
		return ImageRegistry.get_person_info(actor).get("name", "")
	if actor == "nurse":
		return NURSE.get(LocaleManager.language, "")
	return ""

static func cut(page: Array, home: String) -> Dictionary:
	if page.size() != 3 or home.is_empty():
		return {}
	var block: String = page[0]
	var line := int(page[1])
	var actor: String = page[2]
	var hall := home == "goshiwon_room"
	var s := {
		"channel":"narration", "participants":["player"], "portrait_role":"none",
		"background":home, "portrait":"", "speaker":actor, "insert":"",
		"ambience":"room" if hall else ("oneroom" if home == "apartment" else "apartment"), "reveal":false
	}
	match block:
		"platform", "stew", "room_memory", "room_moved", "decide", "invite_yes", "hide_more", "hide_gate", "lead":
			if block == "platform":
				_place(s,"seoul_station_parents_concourse","subway")
			elif block == "hide_gate":
				_place(s,"seoul_station_parents_ticket_gate","subway")
			elif block == "lead":
				_place(s,"year2_winter_street_night","street")
			else:
				_place(s,"gukbap_restaurant_night","cafe")
			_parents(s)
		"bundle", "late":
			_hall(s,hall)
			if block == "bundle":
				_parents(s)
			s.insert = "y2_door_room" if hall else "y2_door_home"
			s.reveal = line == 0
			s.portrait = ""
		"hall_manager", "laundry", "laundry_moved", "screw":
			_parents(s)
		"alone", "ticket", "cold":
			if block != "alone":
				_hall(s,hall)
		"collapse", "weekend_wait", "transfer_wait", "favor_ask", "favor_reply", "fare":
			s.background = ImageRegistry.night_home_background(home)
			if block == "collapse":
				_remote(s, "mother", "phone", line == 0)
			elif block == "weekend_wait" and line == 0:
				_remote(s,"mother","phone")
			elif block == "transfer_wait":
				_remote(s, "mother", "message")
			elif block == "favor_ask":
				_remote(s, "sangchul", "phone")
			elif block == "favor_reply":
				if line < 2:
					_remote(s,"mother","phone",line == 0)
				else:
					_remote(s,"sangchul","message")
		"train_wait":
			_place(s,"ktx_changwon_first_train_predawn","ktx_rail")
		"fruit", "window", "lever", "back", "back_later", "quiet", "outside_bag", "outside_stairs":
			_place(s,"hospital","hospital")
			if block == "window":
				# They are behind the door. Neither is talking to the player.
				s.participants.append_array(["father","nurse"])
			if block in ["lever", "back", "back_later", "quiet"]:
				s.participants.append("father")
				s.insert = "y2_door_ward"
				s.reveal = block == "lever" and line == 0
		"stamp_in", "promise_in", "shown", "hidden", "palm", "cups_in", "benefactor":
			# This is the existing daylight ward (bed on the left).
			# The Changwon night room has a dark window at noon.
			_place(s,"burnout","hospital")
			s.participants.append("father")
			s.channel = "in_person"
			s.portrait = "father_hospitalized"
		"machine", "machine_hidden", "knock_reply", "knee_reply":
			_place(s,"hospital","hospital")
			s.channel = "in_person"
			s.participants.append("mother")
			s.portrait = "mother"
		"outside_ticket":
			_place(s, "ktx_changwon_winter_night_w188", "ktx_rail")
		"mother_train":
			_place(s,"ktx_changwon_winter_night_w188","ktx_rail")
			_remote(s, "mother", "phone", line == 0)
		"call", "pears", "peeled", "oranges", "checked", "tightened":
			_remote(s, "father", "phone", block == "call" and line == 0)
		"duration", "told", "short", "snow":
			pass
		"diary_reply", "thanks", "thanks_no_ward", "thanks_no_scarf", "thanks_pears", "friend", "greeting", "stain":
			s.background = ImageRegistry.night_home_background(home)
			if block == "friend" or block == "greeting":
				_remote(s,"jaehyuk" if block == "friend" else "sangchul","message")
		_:
			return {}
	if not s.portrait.is_empty():
		s.portrait_role = "present"
	return s

static func _place(s: Dictionary, place: String, sound: String) -> void:
	s.background = place
	s.ambience = sound

static func _hall(s: Dictionary, hall: bool) -> void:
	if hall:
		_place(s,"goshiwon_hallway","goshiwon_hallway")

static func _parents(s: Dictionary) -> void:
	s.channel = "in_person"
	s.participants.append_array(["father","mother"])
	if s.speaker == "father":
		s.portrait = "father_home"
	elif s.speaker == "mother":
		s.portrait = "mother"

static func _remote(s: Dictionary, actor: String, kind: String, incoming: bool = false) -> void:
	s.participants.append(actor)
	s.remote_actor = actor
	s.channel = kind
	s.state = "incoming" if incoming else "connected"
	if kind == "message":
		s.state = "sent" if s.speaker == "player" else "received"
