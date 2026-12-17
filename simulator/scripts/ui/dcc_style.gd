extends RefCounted
## UI02 colour roles. Artwork and 3D materials are independent of the interface.
## GOLD is the fill of a primary control, AMBER is its text-only equivalent.
const FONT := preload("res://assets/Label.otf")
const DIGITS := preload("res://assets/BarlowCondensed-SemiBold.ttf")
static var light := false
static var CASE: Color:
	get: return Color("eeede8") if light else Color("242829")
static var WELL: Color:
	get: return Color("fbfaf6") if light else Color("181b1e")
static var LINE: Color:
	get: return Color("c9c8c1") if light else Color("45484a")
static var TEXT: Color:
	get: return Color("212527") if light else Color("fffefa")
static var DIM: Color:
	get: return Color("52595c") if light else Color("c6c9c7")
static var AMBER: Color:
	get: return Color("874900") if light else Color("f4b458")
static var ERROR: Color:
	get: return Color("a63224") if light else Color("ff9380")
static var DISABLED: Color:
	get: return Color("787c7c") if light else Color("909495")
static var DOCK: Color:
	get: return Color("f7f7f3") if light else Color("212425")
static var GOLD: Color:
	get: return Color("f6b04b") if light else Color("f4b458")
const ON_GOLD := Color("181b1e")

const SYMBOLS := {
	"settings": "M10 2h4l.6 2.5 2 .9 2.3-1.2 2.8 3-1.3 2.2.8 2 2.3.6v3l-2.5.6-.8 1.5 1 2-2.8 2.7-2.2-1-1.8.7-.5 2.1h-4l-.6-2.3-1.7-.6-2 1-2.9-2.8 1-2.1-.8-1.6-2.2-.6v-3L3 11l.7-1.8-1-2.3 2.9-2.7 2.2 1 1.7-.7ZM8.6 12.8a3.4 3.4 0 1 0 6.8 0 3.4 3.4 0 1 0-6.8 0",
	"build": "M5 21C5 12 8 7 15 3M12 21c0-6 2-10 8-13M2 18h13M4 11l12 5M8 5l10 8",
	"cars": "M5 7Q5 3 12 3T19 7V16Q19 18 17 18H7Q5 18 5 16ZM5 11H19M12 6V11M8 14.5h1m6 0h1M9 18l-4 4m10-4 4 4M5 6h14M8 21h8",
	"drive": "M5 19C-.2 14 2 3 12 3s12.2 11 7 16ZM12 15l4-6M5.5 13H7m10 0h1.5M12 6v1M7 8l1 1M13.2 15a1.2 1.2 0 1 1-2.4 0 1.2 1.2 0 1 1 2.4 0Z",
	"view": "M4 7h3l2-3h6l2 3h3a2 2 0 0 1 2 2v9a2 2 0 0 1-2 2H4a2 2 0 0 1-2-2V9q0-2 2-2ZM16 13a4 4 0 1 0-8 0 4 4 0 1 0 8 0Z",
	"menu": "M3 6h18M3 12h18M3 18h18",
	"eye": "M2 12Q12-3 22 12Q12 27 2 12ZM8.6 12a3.4 3.4 0 1 0 6.8 0 3.4 3.4 0 1 0-6.8 0",
}
const STATES := ["normal","hover","pressed","disabled"]

static func surface(color: Color, radius := 6, edge := Color.TRANSPARENT, shadow := 0) -> StyleBoxFlat:
	var skin := StyleBoxFlat.new()
	skin.bg_color = color
	skin.set_corner_radius_all(radius)
	if edge.a:
		skin.border_color = edge
		skin.set_border_width_all(1)
	if shadow:
		skin.shadow_color = Color(0,0,0,0.28)
		skin.shadow_size = shadow
		skin.shadow_offset = Vector2(0,2)
	return skin

static func button(b: Button, tone: String) -> void:
	if b.get_meta("tone","") == tone and b.get_meta("light",false) == light:
		return
	b.set_meta("tone",tone)
	b.set_meta("light",light)
	var plain := tone in ["dock","active","top"]
	var accent := tone == "gold"
	var selected := tone in ["ink","active"]
	var pale := light and tone != "top"
	var face := Color.TRANSPARENT if plain else (WELL if pale else Color("393d40"))
	if accent:
		face = GOLD
	elif tone == "ink":
		face = Color("ffe8c5") if pale else Color("453929")
	for state in STATES:
		var bg := face
		var fg := ON_GOLD if accent else (AMBER if selected else TEXT)
		if tone == "top":
			fg = Color("fffefa")
		var edge := Color.TRANSPARENT if plain or accent else (AMBER if selected else LINE)
		if state == "hover":
			bg = Color(0,0,0,0.06) if pale else Color(1,1,1,0.08)
			if not plain:
				bg = face.darkened(0.055) if pale and not accent else face.lightened(0.08)
			if plain:
				fg = Color("f4b458") if tone == "top" else AMBER
		elif state == "pressed":
			bg = Color(0,0,0,0.2) if plain else face.darkened(0.12)
		elif state == "disabled":
			bg = Color.TRANSPARENT if plain else (Color("e4e4df") if pale else Color("2c3032"))
			fg = DISABLED
			edge = Color.TRANSPARENT
		var style := surface(bg,4,edge)
		style.set_content_margin_all(0)
		if tone in ["dock","active"]:
			style.content_margin_left = 11
			style.content_margin_right = 7
		b.add_theme_stylebox_override(state,style)
		b.add_theme_color_override("font_color" if state=="normal" else "font_"+state+"_color",fg)
		b.add_theme_color_override("icon_"+state+"_color",fg)

static func icon(path: String) -> Texture2D:
	# Rasterise the original line icons once, at double the largest UI scale.
	var source := '<svg xmlns="http://www.w3.org/2000/svg" width="24" height="24" viewBox="0 0 24 24"><path d="%s" fill="none" stroke="white" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round"/></svg>' % path
	var image := Image.new()
	var result := image.load_svg_from_string(source,4.0)
	assert(result == OK)
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)
