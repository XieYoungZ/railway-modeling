extends RefCounted
## Keep the same swatches on the new-game screen, board editor and in-game menu.
const Finish := preload("res://scripts/ui/dcc_style.gd")
const LABELS := {"maple":"枫木","grass":"草原","desert":"沙漠"}
const SWATCHES := {"maple":Color("dfae6d"),"grass":Color("88a557"),"desert":Color("db8752")}
const ART := {
	"maple": '<path fill="#fce1a4" d="M0 3H24V7Q15 4 10 7T0 7ZM0 15Q8 12 15 14T24 13V20H0Z"/><path fill="none" stroke="#a77144" d="M0 10Q6 12 10 10T24 10M0 17Q4 15 10 16T24 16"/>',
	"grass": '<path fill="#ccda79" d="M0 0H24V9Q11 2 0 14Z"/><path fill="#416c48" d="M0 9Q7 9 20 20H0Z"/><path fill="#719345" d="M2 20Q14 10 24 10V20Z"/><path fill="#e2d996" d="M5 6L8 1 12 6Z"/>',
	"desert": '<path fill="#f9cd80" d="M0 0H24V10L18 6 13 11 8 7 0 12Z"/><circle fill="#fff1b9" cx="7" cy="5" r="2.6"/><path fill="#a95135" d="M0 12Q12 7 24 15V20H0Z"/><path fill="#f6ae63" d="M0 20Q12 12 24 13V20Z"/>'
}
static var _icons := {}

static func style_button(button: Button, id: String, active: bool) -> void:
	var tone := "ink" if active else "soft"
	if button.get_meta("tone","")==tone and button.get_meta("light",false)==Finish.light \
			and button.icon and button.icon==_icons.get(id):
		return
	Finish.button(button,tone)
	if not _icons.has(id):
		var svg := '<svg xmlns="http://www.w3.org/2000/svg" width="24" height="20"><rect width="24" height="20" fill="#%s"/>%s</svg>' % [SWATCHES[id].to_html(false),ART[id]]
		var image := Image.new()
		var result := image.load_svg_from_string(svg,4.0)
		assert(result == OK)
		image.generate_mipmaps()
		_icons[id] = ImageTexture.create_from_image(image)
	if button.icon != _icons[id]:
		button.icon = _icons[id]
		button.expand_icon = true
		button.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		button.add_theme_constant_override("icon_max_width",22)
		button.add_theme_constant_override("h_separation",8)
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	var text_width := Finish.FONT.get_string_size(button.text,HORIZONTAL_ALIGNMENT_LEFT,-1,button.get_theme_font_size("font_size")).x
	var inset := floorf((button.size.x-30-text_width)*0.5)
	# Restore the colours of the art after applying the monochrome button theme.
	for state in Finish.STATES:
		button.get_theme_stylebox(state).content_margin_left = maxf(5,inset)
		button.add_theme_color_override("icon_"+state+"_color",Color(1,1,1,0.55 if state=="disabled" else 1.0))
