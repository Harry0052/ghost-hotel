class_name Pal
extends RefCounted
## Ghost Hotel palette. The four blueprint tokens are PLUM (midnight), GOLD
## (lantern light), MINT and LINEN; everything else is derived. Room traits
## always show an icon and a word, never a colour alone.

const PLUM := Color("272445")
const GOLD := Color("ECC585")
const MINT := Color("86C8C0")
const LINEN := Color("F4EAE0")

const PLUM_DEEP := Color("1A1832")
const PLUM_SOFT := Color("3A3663")
const PLUM_PALE := Color("57528A")
const GOLD_DEEP := Color("C99A4E")
const GOLD_PALE := Color("F6DFAF")
const MINT_DEEP := Color("4E9A91")
const LINEN_DEEP := Color("E2D4C5")
const INK := Color("231F3B")          # text on linen
const INK_SOFT := Color("564F72")
const WALL := Color("6B4E5E")
const WALL_DUSTY := Color("4A4458")
const FLOOR := Color("8A5E4A")
const ROSE := Color("D9707A")
const GHOST := Color("F7F4FF")
const WHITE := Color("FFFFFF")


static func ui() -> Dictionary:
	return {
		"bg": PLUM,
		"surface": LINEN,
		"surface_alt": LINEN_DEEP,
		"primary": GOLD,
		"on_primary": INK,
		"accent": MINT,
		"on_accent": INK,
		"text": INK,
		"text_dim": INK_SOFT,
		"danger": ROSE,
		"success": MINT_DEEP,
		"outline": Color(0, 0, 0, 0.14),
	}
