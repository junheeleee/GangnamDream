extends RefCounted

## Opening recruitment calendar shared by the public demo and the full story.
const APPLICATION := "story_pressure"
const INTERVIEW := "v2_hanbit_interview"
const OFFER := "v2_hanbit_offer_message"
const WEEK := {APPLICATION: 1, INTERVIEW: 5, OFFER: 17}
const PREFIX := "receipt:application:hanbit_ops_2026q1:"
const RECEIPT := {
	APPLICATION: PREFIX + "submitted",
	INTERVIEW: PREFIX + "interviewed",
	OFFER: PREFIX + "resolved",
}


static func scheduled_event(week: int, flags: Dictionary) -> String:
	if week == WEEK[INTERVIEW] and flags.get(RECEIPT[APPLICATION], false):
		return INTERVIEW
	if week == WEEK[OFFER] and flags.get(RECEIPT[INTERVIEW], false):
		return OFFER
	return ""


static func appointment_week(month: int) -> int:
	for id in [INTERVIEW, OFFER]:
		var week: int = WEEK[id]
		if (week - 1) / 4 + 1 == month:
			return week
	return 0


static func allows_rescue(flags: Dictionary, full_session: Dictionary) -> bool:
	if not flags.get(RECEIPT[INTERVIEW], false):
		return true
	if flags.get(RECEIPT[OFFER], false):
		var reads: Dictionary = full_session.get("read_receipts", {})
		for read in reads.get(str(WEEK[OFFER]), []):
			if read.get("event_id") == OFFER and read.get("choice_index") == 1:
				return true
	return false
