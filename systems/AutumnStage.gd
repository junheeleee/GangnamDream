extends RefCounted

# Each item is [block, source paragraph, actor]. Screen wraps and the language
# never advance this cursor. Result paragraphs start again at zero.
const STAFF := {
	"agent":{"ko":"부동산 사장","en":"Real estate agent","ja":"不動産屋の店主","zh-CN":"房产中介","zh-TW":"房仲"},
	"resident":{"ko":"세입자","en":"Tenant","ja":"入居者","zh-CN":"租户","zh-TW":"房客"},
	"owner":{"ko":"국숫집 아주머니","en":"Noodle shop owner","ja":"麺屋のおばさん","zh-CN":"面馆老板娘","zh-TW":"麵店老闆娘"}
}

static func caption(actor: String, player: String) -> String:
	if actor == "player":
		return LocaleManager.localize_player_name(player)
	if actor in ["daeun", "jiyeon", "mother"]:
		return ImageRegistry.get_person_info("eun_mom" if actor == "mother" else actor).get("name", "")
	return STAFF.get(actor, {}).get(LocaleManager.language, "")


static func cut(scene: Dictionary, result: int, source: int) -> Dictionary:
	var pages: Array = scene.get("autumn_pages" if result < 0 else "autumn_result_pages", [])
	if source < 0 or source >= pages.size() or result > 0:
		return {}
	var page: Array = pages[source]
	if page.size() != 3:
		return {}
	var block: String = page[0]
	var i := int(page[1])
	var actor: String = page[2]
	var shot := {
		"channel":"in_person", "participants":["player"], "portrait_role":"none",
		"background":"", "autumn_portrait":"", "autumn_speaker":actor, "insert":"",
		"blackout":false, "ambience":"", "reveal":false, "detail":""
	}
	match block:
		"d_store", "d_spoke", "d_water", "d_repair", "d_sheets", "d_adding", "d_wish", "d_tomorrow", \
		"d_signature", "d_rules", "d_told", "d_untold", "d_pen", "d_silence":
			_location(shot, "convenience_night_dry", "convenience", "daeun", "daeun_normal")
			if block == "d_store" and i == 0:
				_solo(shot)
		"d_foil", "d_ramen", "d_thursday", "d_tape":
			_location(shot, "autumn_basement", "oneroom", "daeun", "daeun_regular_offduty")
			if block == "d_tape":
				shot.blackout = true
				shot.autumn_portrait = ""
			elif block == "d_foil" and i in [13,14,15,16]:
				# Minjun hears Daeun, not her mother. Only Daeun stands here.
				_family_call(shot, i == 13)
		"d_bench", "d_sleep", "d_try", "d_list", "d_credit", "d_shade":
			_location(shot, "autumn_plaza", "street", "daeun", "daeun_regular_offduty")
			if (block == "d_bench" and i == 12) or block in ["d_sleep","d_try","d_list","d_credit"] \
					or (block == "d_shade" and i < 2):
				_insert(shot,"autumn_lunch",block=="d_bench")
			elif block == "d_bench" and i >= 9:
				shot.autumn_portrait = ""
		"d_phone":
			_location(shot,"street_day","street","daeun","daeun_amusement")
			if i < 3:
				_family_call(shot,false)
		"d_flat":
			_location(shot,"rental_viewing","oneroom","daeun","daeun_amusement")
		"d_hometown":
			if i < 3:
				_location(shot,"street_day","street","daeun","daeun_amusement")
			elif i < 6:
				_location(shot,"daeun_mother_home_dining","family_home","daeun","eun_mom" if i==5 else "daeun_amusement")
				shot.participants.append("mother")
			else:
				_location(shot,"intercity_coach_window","highway","daeun")
		"d_terminal", "d_refund", "d_departure", "d_wallet":
			_location(shot,"autumn_vacant" if block=="d_wallet" else "autumn_terminal","street","daeun","daeun_amusement")
			if block in ["d_departure","d_wallet"]:
				_solo(shot)
		"d_pancake", "d_stall0", "d_stall1", "d_future0", "d_button", "d_visit", "d_ask", "d_yes", "d_friend":
			if block == "d_friend" and i == 3:
				_location(shot,"sinchon_bus_stop_after_rain_night","street")
				_solo(shot)
			else:
				_location(shot,"pojangmacha","hoesik","daeun","daeun_autumn_button")
				if (block == "d_button" and i == 4) or block in ["d_ask","d_future0","d_yes","d_friend"]:
					shot.autumn_portrait = ""
		"d_first_kiss", "d_number":
			_location(shot,"sinchon_bus_stop_distant_bus_night","street","daeun","daeun_office")
			if block == "d_first_kiss" and i >= 5:
				shot.autumn_portrait = ""
		"d_blanket","j_text0","j_text1","j_evening","j_later","j_other_night","j_bus","j_alarms","j_circle","j_package","j_read_together":
			if block == "j_read_together":
				_location(shot,"current_housing","current_housing","daeun","daeun_regular_offduty")
			else:
				_location(shot,"current_housing" if block == "j_package" else "autumn_night_home","current_housing")
				_solo(shot)
				if block in ["d_blanket","j_evening","j_later","j_other_night","j_text0","j_text1"] and actor != "":
					_message(shot,"daeun" if block=="d_blanket" else "jiyeon")
				elif block == "j_package" and i in [1,2]:
					# Text handwritten on a receipt, no phone or Jiyeon here.
					shot.detail = "receipt"
					shot.autumn_speaker = ""
		"j_noodles","j_left","j_busy","j_magazine","j_window","j_wall","j_sunday":
			_location(shot,"gukbap_restaurant_night","hoesik","jiyeon","jiyeon_normal")
		"j_hill":
			_location(shot,"autumn_stairs" if i < 7 else "rental_viewing",
				"street" if i < 7 else "oneroom","jiyeon","jiyeon_normal")
			shot.participants.append("agent")
			if i >= 12:
				shot.background = "autumn_jamb"
				shot.participants.append("resident")
				shot.autumn_portrait = ""
			if actor == "agent":
				shot.autumn_portrait = ""
		"j_line","j_not_asking","j_timing":
			_location(shot,"autumn_stairs","street","jiyeon")
			_insert(shot,"autumn_hill",block=="j_line" and i==0)
		"j_heels","j_borrow","j_when","j_return":
			_location(shot,"autumn_stairs","street","jiyeon","jiyeon_normal")
			if block=="j_heels" and i in [4,7]:
				shot.detail = "slides"
			if block=="j_return" and i==1:
				_solo(shot)
		"j_two","j_two_weeks","j_customer","j_cover":
			_location(shot,"gukbap_restaurant_night","hoesik","jiyeon")
			if block=="j_two":
				if i < 5:
					_solo(shot)
					if i == 1:
						_message(shot,"jiyeon")
					elif i == 4:
						shot.detail = "approaching_slides"
				elif i < 13:
					_insert(shot,"autumn_noodles",i==5)
				elif i in [19,20]:
					shot.participants.append("owner")
				elif i >= 21:
					shot.autumn_portrait = "jiyeon_autumn_tear"
		"j_morning", "j_afternoon","j_departure","j_friend","j_asked","j_choose","j_answer0","j_accept","j_decline", \
		"j_other_gate","j_sorry","j_test","j_wave":
			_location(shot,"autumn_gate_am" if block=="j_morning" else "autumn_gate_pm",
				"street","jiyeon","jiyeon_autumn_exam")
			if block == "j_morning" and i == 7:
				shot.background = "autumn_gate_open"
				_solo(shot)
			elif (block == "j_afternoon" and i == 0) \
					or (block == "j_decline" and i == 4) or (block == "j_wave" and i == 6):
				_solo(shot)
			elif block == "j_morning" and i == 5:
				shot.detail = "pen"
				shot.autumn_speaker = ""
				shot.autumn_portrait = ""
			elif block == "j_accept" and i < 4:
				shot.autumn_portrait = ""
		_:
			return {}
	if shot.autumn_portrait != "":
		shot.portrait_role = "present"
	return shot


# The caller resolves current_housing from the replay snapshot or live save.
# World keys are those of BGMPlayer, not filenames or crowd stems.
static func resolve(shot: Dictionary, home: String) -> Dictionary:
	if shot.is_empty():
		return {}
	var view := shot.duplicate()
	if view.ambience == "current_housing":
		if home.is_empty():
			return {}
		view.background = ImageRegistry.night_home_background(home) if view.background == "autumn_night_home" else home
		view.ambience = BGMPlayer._resolve_dynamic_ambience_key("current_housing")
	if not BGMPlayer.AMBIENCE_TRACKS.has(view.ambience):
		return {}
	return view


static func _location(s: Dictionary, place: String, sound: String, person: String = "", face: String = "") -> void:
	s.background = place
	s.ambience = sound
	if person != "":
		s.participants.append(person)
	s.autumn_portrait = face


static func _solo(s: Dictionary) -> void:
	s.participants = ["player"]
	s.channel = "narration"
	s.autumn_portrait = ""


static func _message(s: Dictionary, to: String) -> void:
	s.participants.append(to)
	s.remote_actor = to
	s.channel = "message"
	s.state = "sent" if s.autumn_speaker == "player" else "received"


static func _family_call(s: Dictionary, incoming: bool) -> void:
	s.channel = "phone"
	s.remote_actor = "mother"
	# Her available portraits have both hands visible away from her ear.
	# Stay with the room or street until the call is over.
	s.autumn_portrait = ""
	s.state = "incoming" if incoming else "connected"
	s.participants.append("mother")


static func _insert(s: Dictionary, art: String, first: bool) -> void:
	s.insert = art
	s.autumn_portrait = ""
	s.reveal = first
