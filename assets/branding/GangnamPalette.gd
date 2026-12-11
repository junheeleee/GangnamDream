extends RefCounted
## sRGB. Gold is the middle stop of both official skyline wordmarks.
const GOLD := Color("#edbb51")
const INK_HEX := "#111216"
const INK := Color(INK_HEX)
const PAPER_HEX := "#e9dfc6"
const PAPER := Color(PAPER_HEX)
const GOLD_ON_PAPER := Color("#765321")

## Use the gold ink that is most legible on the painted surface.
static func focus_on(surface: Color) -> Color:
	var luminance := surface.srgb_to_linear().get_luminance() + 0.05
	var gold := GOLD.srgb_to_linear().get_luminance() + 0.05
	var umber := GOLD_ON_PAPER.srgb_to_linear().get_luminance() + 0.05
	return GOLD if gold / luminance >= luminance / umber else GOLD_ON_PAPER
