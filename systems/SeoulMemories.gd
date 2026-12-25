extends RefCounted
## Four postcard sheets. Album ownership is permanent. The story behind
## a card stays in the playthrough where it happened.
const TEXT := preload("res://locale/seoul_walks.json")
const SHEETS := ["outing_han","outing_city","outing_north","outing_south"]
const CARDS := ["picnic","cycle","spark","steam","noodle","leather","mail","roof",
	"ikseon","palace","hongdae","namsan","yeouido","jamsil","hannam","cheongdam"]
const COLLECTION := "seoul_cards"


static func line(id: String) -> String:
	return LocaleManager.saved_story_line(TEXT.data[id][LocaleManager.language])


static func picture(id: String) -> AtlasTexture:
	var idx := CARDS.find(id)
	if idx < 0: return null
	var card := AtlasTexture.new()
	card.atlas = load(ImageRegistry.LIFE_PRINTS[SHEETS[idx / 4]])
	var half := card.atlas.get_size() / 2
	card.region = Rect2(Vector2(idx%2,idx%4/2)*half+Vector2(9,8),half-Vector2(18,42))
	if id == "mail":
		# Keep the edge of the postcard rack outside the print.
		card.region = Rect2(Vector2(46,half.y+8),half-Vector2(92,90))
	card.filter_clip = true
	return card


static func season(week: int) -> String:
	return CARDS[posmod(week/4-3,12)/3]


static func unlocked(week: int) -> int:
	return 2 * clampi((week-1)/48,0,4)


static func local_card(index: int, week: int) -> String:
	return season(week) if index == 0 else CARDS[4+index]
