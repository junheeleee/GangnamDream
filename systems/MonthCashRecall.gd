extends RefCounted
## One dated note can share a week with an older recall. It never replays a settlement.
const NOTE := "story_month_cash_note"
const HELP := "story_month_cash_help"
const VIEW := "full_story_month_cash_view"

static func due_id(flags: Dictionary, turn: int) -> String:
	var raw_view: Variant = flags.get(VIEW, {})
	if not raw_view is Dictionary or not raw_view.get("followup") is Dictionary:
		return ""
	var view: Dictionary = raw_view
	var note: Dictionary = view["followup"]
	var closed := int(note.get("closing_turn", -10))
	if closed < 4 or closed % 4 != 0 or turn < closed + 1 or turn > closed + 2 or int(view.get("acknowledged_turn", -1)) != closed:
		return ""
	if note.get("played", false):
		return ""
	return HELP if note.get("ask", false) else NOTE


static func record_closing(
		view: Dictionary, pending: Dictionary, first_payment: int, assets: int, negative_months: int) -> void:
	var note := {"closing_turn": int(pending["closing_turn"])}
	var required := int(pending["housing_expense"]) + int(pending["loan_interest"])
	var opening_assets: Variant = view.get("opening", {}).get("assets")
	if pending.get("complete_month") and (opening_assets is int or opening_assets is float) \
			and is_finite(float(opening_assets)):
		var change := assets - int(opening_assets)
		if change < 0 and required > 0 and -change * 2 >= required:
			note["net_loss"] = -change
			pending["net_loss"] = -change
	if first_payment > 0:
		note["first_side"] = first_payment
		pending["first_side"] = first_payment
	if negative_months == 1:
		note["overdrawn"] = int(pending["closing_money"])
	# A request neither creates a loan nor promises an answer from Mother.
	if negative_months >= 3 or assets <= -50000000:
		if not view.get("help_offered_this_spell", false):
			note["ask"] = true
			if GameState.flags.get("asked_mother_about_cash_shortfall", false):
				note["asked_before"] = true
			note["closing_balance"] = int(pending["closing_money"])
	if negative_months == 0 and assets > -50000000:
		view.erase("help_offered_this_spell")
	# Keep the loss on the receipt. Reopen the notebook only for a new circumstance.
	if int(pending["closing_turn"]) <= 48 and note.has("net_loss"):
		var signature: Array = [note.net_loss, GameState.current_job.get("id", ""), pending.get("monthly_income", 0)]
		if signature == view.get("last_read_cash_loss", []) and note.size() == 2:
			view.erase("followup")
			return
		note["loss_signature"] = signature
	if note.size() > 1:
		view["followup"] = note
	else:
		view.erase("followup")


static func complete(flags: Dictionary, event_id: String, turn: int) -> void:
	if event_id not in [NOTE, HELP] or due_id(flags, turn) != event_id:
		return
	var view: Dictionary = flags[VIEW]
	view["followup"]["played"] = true
	if view.followup.has("loss_signature"):
		view["last_read_cash_loss"] = view.followup.loss_signature
	if event_id == HELP:
		view["help_offered_this_spell"] = true


static func entry_text(note: Dictionary) -> String:
	var lines: PackedStringArray = []
	if note.has("first_side"):
		lines.append(LocaleManager.ui("첫 의뢰비 %s. 그 옆에 별표를 하나 그렸다.", "Pay for the first commission, %s. He drew a star next to it.") % GameState.format_money(note["first_side"]))
	if note.has("net_loss"):
		lines.append(LocaleManager.ui("한 달 사이에 줄어든 순자산, %s. 다시 빼 봐도 같은 숫자였다.", "Net worth down over the month, %s. He did the subtraction again and got the same number.") % GameState.format_money(note["net_loss"]))
	if note.has("overdrawn"):
		lines.append(LocaleManager.ui("월말 잔액 %s. 앞에 붙은 빼기표를 다시 들여다봤다.", "Month-end balance, %s. He took another look at the minus sign in front of it.") % GameState.format_money(note["overdrawn"]))
	elif note.has("closing_balance"):
		lines.append(LocaleManager.ui("월말 통장 잔액, %s.", "Month-end bank balance, %s.") % GameState.format_money(note["closing_balance"]))
	if note.get("asked_before", false):
		lines.append(LocaleManager.ui("‘지난번에도 부탁했는데.’ 거기까지 썼다가 지웠다.", "“I know I already asked.” He typed that much, then erased it."))
	return "\n\n".join(lines)
