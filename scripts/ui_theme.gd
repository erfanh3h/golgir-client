class_name UITheme
extends RefCounted

## Shared warm Persian teahouse visual theme and helpers (Vazirmatn RTL, gold/espresso/turquoise palette).

const FONT_REG_PATH := "res://assets/fonts/Vazirmatn-Regular.ttf"
const FONT_MED_PATH := "res://assets/fonts/Vazirmatn-Medium.ttf"
const FONT_BOLD_PATH := "res://assets/fonts/Vazirmatn-Bold.ttf"
const FONT_XBOLD_PATH := "res://assets/fonts/Vazirmatn-ExtraBold.ttf"

const COL_BG_DARK := Color(0.075, 0.048, 0.038, 0.94)
const COL_PANEL := Color(0.115, 0.074, 0.056, 0.92)
const COL_PANEL_SOFT := Color(0.145, 0.095, 0.072, 0.86)
const COL_GOLD := Color(0.89, 0.68, 0.29, 1.0)
const COL_GOLD_BRIGHT := Color(0.98, 0.84, 0.48, 1.0)
const COL_GOLD_DIM := Color(0.62, 0.46, 0.22, 0.7)
const COL_TURQUOISE := Color(0.18, 0.64, 0.62, 1.0)
const COL_TURQUOISE_SOFT := Color(0.14, 0.46, 0.45, 0.35)
const COL_CRIMSON := Color(0.76, 0.24, 0.22, 1.0)
const COL_EMERALD := Color(0.24, 0.72, 0.44, 1.0)
const COL_TEXT := Color(0.97, 0.93, 0.84, 1.0)
const COL_TEXT_MUTED := Color(0.78, 0.70, 0.58, 1.0)

static var _f_reg: Font
static var _f_med: Font
static var _f_bold: Font
static var _f_xbold: Font

static func font_regular() -> Font:
	if _f_reg == null:
		_f_reg = load(FONT_REG_PATH)
	return _f_reg

static func font_medium() -> Font:
	if _f_med == null:
		_f_med = load(FONT_MED_PATH)
	return _f_med

static func font_bold() -> Font:
	if _f_bold == null:
		_f_bold = load(FONT_BOLD_PATH)
	return _f_bold

static func font_extrabold() -> Font:
	if _f_xbold == null:
		_f_xbold = load(FONT_XBOLD_PATH)
	return _f_xbold

static func make_panel_style(bg: Color = COL_PANEL, border: Color = COL_GOLD_DIM, radius: int = 14, border_w: int = 2) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_w)
	sb.set_corner_radius_all(radius)
	sb.shadow_color = Color(0, 0, 0, 0.42)
	sb.shadow_size = 10
	sb.shadow_offset = Vector2(0, 4)
	return sb

static func style_button(btn: Button, primary: bool = false, accent: Color = COL_GOLD, radius: int = 12, font_sz: int = 18) -> void:
	btn.add_theme_font_override("font", font_bold())
	btn.add_theme_font_size_override("font_size", font_sz)
	btn.text_direction = Control.TEXT_DIRECTION_RTL
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

	var normal := StyleBoxFlat.new()
	var hover := StyleBoxFlat.new()
	var pressed := StyleBoxFlat.new()
	var disabled := StyleBoxFlat.new()
	for sb in [normal, hover, pressed, disabled]:
		sb.set_corner_radius_all(radius)
		sb.content_margin_left = 18
		sb.content_margin_right = 18
		sb.content_margin_top = 10
		sb.content_margin_bottom = 10

	if primary:
		normal.bg_color = Color(accent.r * 0.85, accent.g * 0.72, accent.b * 0.55, 0.96)
		normal.border_color = Color(1.0, 0.92, 0.65, 0.85)
		normal.set_border_width_all(2)
		normal.shadow_color = Color(accent.r, accent.g, accent.b, 0.28)
		normal.shadow_size = 10

		hover.bg_color = accent.lightened(0.14)
		hover.border_color = Color(1, 0.97, 0.82, 1)
		hover.set_border_width_all(2)
		hover.shadow_color = Color(accent.r, accent.g, accent.b, 0.45)
		hover.shadow_size = 14

		pressed.bg_color = accent.darkened(0.22)
		pressed.border_color = accent
		pressed.set_border_width_all(2)

		disabled.bg_color = Color(0.24, 0.20, 0.17, 0.7)
		disabled.border_color = Color(0.4, 0.35, 0.3, 0.4)
		disabled.set_border_width_all(1)

		btn.add_theme_color_override("font_color", Color(0.12, 0.06, 0.02, 1))
		btn.add_theme_color_override("font_hover_color", Color(0.08, 0.04, 0.01, 1))
		btn.add_theme_color_override("font_pressed_color", Color(0.14, 0.08, 0.03, 1))
		btn.add_theme_color_override("font_disabled_color", Color(0.55, 0.5, 0.45, 0.8))
	else:
		normal.bg_color = Color(0.14, 0.095, 0.072, 0.92)
		normal.border_color = Color(accent.r, accent.g, accent.b, 0.65)
		normal.set_border_width_all(2)

		hover.bg_color = Color(0.22, 0.145, 0.105, 0.96)
		hover.border_color = accent.lightened(0.15)
		hover.set_border_width_all(2)

		pressed.bg_color = Color(0.10, 0.065, 0.05, 0.96)
		pressed.border_color = accent
		pressed.set_border_width_all(2)

		disabled.bg_color = Color(0.12, 0.09, 0.08, 0.55)
		disabled.border_color = Color(0.4, 0.35, 0.3, 0.3)
		disabled.set_border_width_all(1)

		btn.add_theme_color_override("font_color", COL_TEXT)
		btn.add_theme_color_override("font_hover_color", COL_GOLD_BRIGHT)
		btn.add_theme_color_override("font_pressed_color", COL_GOLD)
		btn.add_theme_color_override("font_disabled_color", Color(0.55, 0.48, 0.42, 0.65))

	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", pressed)
	btn.add_theme_stylebox_override("disabled", disabled)
	btn.add_theme_stylebox_override("focus", hover)

static func make_label(text: String, size: int = 16, color: Color = COL_TEXT, bold: bool = false, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_RIGHT) -> Label:
	var lbl := Label.new()
	lbl.text = text
	lbl.text_direction = Control.TEXT_DIRECTION_RTL
	lbl.horizontal_alignment = align
	lbl.add_theme_font_override("font", font_bold() if bold else font_regular())
	lbl.add_theme_font_size_override("font_size", size)
	lbl.add_theme_color_override("font_color", color)
	return lbl

static func make_rtl_richtext(size: int = 15, color: Color = COL_TEXT) -> RichTextLabel:
	var rt := RichTextLabel.new()
	rt.bbcode_enabled = true
	rt.fit_content = true
	rt.scroll_active = false
	rt.text_direction = Control.TEXT_DIRECTION_RTL
	rt.add_theme_font_override("normal_font", font_regular())
	rt.add_theme_font_override("bold_font", font_bold())
	rt.add_theme_font_size_override("normal_font_size", size)
	rt.add_theme_font_size_override("bold_font_size", size)
	rt.add_theme_color_override("default_color", color)
	return rt
