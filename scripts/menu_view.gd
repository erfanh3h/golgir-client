class_name MenuView
extends Control

## Atmospheric Persian teahouse main menu with live background, difficulty/mode pills,
## offline stats badge, and big clean navigation buttons!

signal start_game
signal open_tutorials(is_ostad: bool)

var _diff_btns: Array[Button] = []
var _mode_btns: Array[Button] = []
var _lbl_stats: Label
var _lbl_tut_progress: Label
var _btn_sound: Button
var _pearl: Node2D
var _t: float = 0.0

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_ui()
	refresh_stats()

func _process(delta: float) -> void:
	_t += delta
	if _pearl != null:
		_pearl.queue_redraw()

func _build_ui() -> void:
	var bg := TextureRect.new()
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var tex_path := "res://assets/textures/teahouse_bg.jpg"
	if ResourceLoader.exists(tex_path):
		bg.texture = load(tex_path)
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	add_child(bg)

	# Subtle dark vignette so the center title card pops richly
	var shade := ColorRect.new()
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.color = Color(0.06, 0.032, 0.022, 0.56)
	add_child(shade)

	# Sound toggle top-left
	_btn_sound = Button.new()
	_btn_sound.position = Vector2(22, 18)
	_btn_sound.pressed.connect(func():
		GameData.sound_enabled = not GameData.sound_enabled
		GameData.save_progress()
		_update_sound_btn()
		if GameData.sound_enabled:
			SoundFX.play("ui_click")
	)
	_update_sound_btn()
	add_child(_btn_sound)

	# Offline badge top-right
	var off_lbl := UITheme.make_label("کاملاً آفلاین • بدون نیاز به اینترنت", 13, UITheme.COL_TEXT_MUTED, false, HORIZONTAL_ALIGNMENT_RIGHT)
	off_lbl.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	off_lbl.offset_left = -280
	off_lbl.offset_right = -24
	off_lbl.offset_top = 24
	add_child(off_lbl)

	# Center Menu Card
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color(0.095, 0.056, 0.042, 0.90), UITheme.COL_GOLD, 22, 2))
	card.custom_minimum_size = Vector2(560, 0)
	center.add_child(card)

	var cm := MarginContainer.new()
	cm.add_theme_constant_override("margin_left", 36)
	cm.add_theme_constant_override("margin_right", 36)
	cm.add_theme_constant_override("margin_top", 26)
	cm.add_theme_constant_override("margin_bottom", 26)
	card.add_child(cm)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	cm.add_child(vb)

	# Gleaming golden Gol emblem
	var emblem_holder := Control.new()
	emblem_holder.custom_minimum_size = Vector2(0, 74)
	vb.add_child(emblem_holder)
	_pearl = Node2D.new()
	_pearl.position = Vector2(244, 37)
	_pearl.draw.connect(_draw_pearl_emblem)
	emblem_holder.add_child(_pearl)

	# Main Title
	var title := Label.new()
	title.text = "گل‌گیر حرفه‌ای"
	title.text_direction = Control.TEXT_DIRECTION_RTL
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_override("font", UITheme.font_extrabold())
	title.add_theme_font_size_override("font_size", 42)
	title.add_theme_color_override("font_color", UITheme.COL_GOLD_BRIGHT)
	vb.add_child(title)

	var sub := UITheme.make_label("آموزش و شبیه‌ساز حرفه‌ای گل یا پوچ • زبان بدن، چهره، مچ و دست", 15, UITheme.COL_TEXT_MUTED, false, HORIZONTAL_ALIGNMENT_CENTER)
	vb.add_child(sub)

	# Stats Banner
	_lbl_stats = UITheme.make_label("", 13, UITheme.COL_TURQUOISE.lightened(0.3), true, HORIZONTAL_ALIGNMENT_CENTER)
	vb.add_child(_lbl_stats)

	vb.add_child(HSeparator.new())

	# Difficulty Selector
	vb.add_child(UITheme.make_label("سطح حریف و استاد:", 13, UITheme.COL_TEXT_MUTED, true, HORIZONTAL_ALIGNMENT_CENTER))
	var diff_row := HBoxContainer.new()
	diff_row.alignment = BoxContainer.ALIGNMENT_CENTER
	diff_row.add_theme_constant_override("separation", 8)
	vb.add_child(diff_row)
	var d_names := ["مبتدی", "حرفه‌ای", "استاد بزرگ"]
	for i in range(3):
		var b := Button.new()
		b.text = d_names[i]
		b.pressed.connect(func():
			SoundFX.play("ui_click", -8.0)
			GameData.difficulty = i
			GameData.save_progress()
			_refresh_selectors()
		)
		diff_row.add_child(b)
		_diff_btns.append(b)

	# Game Mode Selector
	var mode_row := HBoxContainer.new()
	mode_row.alignment = BoxContainer.ALIGNMENT_CENTER
	mode_row.add_theme_constant_override("separation", 8)
	vb.add_child(mode_row)
	var m_names := ["آموزشی (با سرنخ)", "چالش واقعی (بدون راهنما)"]
	for i in range(2):
		var b := Button.new()
		b.text = m_names[i]
		b.pressed.connect(func():
			SoundFX.play("ui_click", -8.0)
			GameData.mode = i
			GameData.save_progress()
			_refresh_selectors()
		)
		mode_row.add_child(b)
		_mode_btns.append(b)

	_refresh_selectors()

	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 6)
	vb.add_child(gap)

	# Primary Actions
	var btn_start := Button.new()
	btn_start.text = "▶ شروع بازی"
	UITheme.style_button(btn_start, true, UITheme.COL_GOLD, 14, 22)
	btn_start.pressed.connect(func():
		SoundFX.play("ui_click")
		start_game.emit()
	)
	vb.add_child(btn_start)

	var btn_tut := Button.new()
	btn_tut.text = "📘 آموزش‌ها (۵۰ گل‌گیری + ۵۰ استاد)"
	UITheme.style_button(btn_tut, false, UITheme.COL_TURQUOISE, 12, 17)
	btn_tut.pressed.connect(func():
		SoundFX.play("ui_click")
		open_tutorials.emit(false)
	)
	vb.add_child(btn_tut)

	var btn_ostad := Button.new()
	btn_ostad.text = "👑 ۵۰ تکنیک استاد حرفه‌ای شدن"
	UITheme.style_button(btn_ostad, false, UITheme.COL_GOLD_DIM, 12, 15)
	btn_ostad.pressed.connect(func():
		SoundFX.play("ui_click")
		open_tutorials.emit(true)
	)
	vb.add_child(btn_ostad)

	_lbl_tut_progress = UITheme.make_label("", 12, UITheme.COL_TEXT_MUTED, false, HORIZONTAL_ALIGNMENT_CENTER)
	vb.add_child(_lbl_tut_progress)

	var btn_quit := Button.new()
	btn_quit.text = "خروج از بازی"
	UITheme.style_button(btn_quit, false, Color(0.55, 0.35, 0.30), 10, 14)
	btn_quit.pressed.connect(func():
		SoundFX.play("ui_click")
		get_tree().quit()
	)
	vb.add_child(btn_quit)

func _draw_pearl_emblem() -> void:
	var pulse := 1.0 + sin(_t * 3.0) * 0.06
	var r := 24.0 * pulse
	_pearl.draw_circle(Vector2.ZERO, r * 1.9, Color(0.95, 0.72, 0.25, 0.14))
	_pearl.draw_circle(Vector2.ZERO, r * 1.4, Color(0.98, 0.80, 0.35, 0.22))
	_pearl.draw_circle(Vector2.ZERO, r, Color(0.58, 0.34, 0.08))
	_pearl.draw_circle(Vector2(-2, -2), r * 0.88, Color(0.90, 0.68, 0.22))
	_pearl.draw_circle(Vector2(-7, -8), r * 0.32, Color(1.0, 0.98, 0.85, 0.85))
	_pearl.draw_arc(Vector2.ZERO, r, 0, TAU, 28, Color(1.0, 0.93, 0.64, 0.9), 2.2, true)

func _refresh_selectors() -> void:
	for i in range(_diff_btns.size()):
		UITheme.style_button(_diff_btns[i], i == GameData.difficulty, UITheme.COL_GOLD, 10, 14)
	for i in range(_mode_btns.size()):
		UITheme.style_button(_mode_btns[i], i == GameData.mode, UITheme.COL_TURQUOISE, 10, 13)

func _update_sound_btn() -> void:
	_btn_sound.text = "🔊 صدا: روشن" if GameData.sound_enabled else "🔇 صدا: خاموش"
	UITheme.style_button(_btn_sound, false, UITheme.COL_GOLD_DIM, 10, 13)

func refresh_stats() -> void:
	var pct := 0
	if GameData.total_rounds > 0:
		pct = int(round(100.0 * float(GameData.total_wins) / float(GameData.total_rounds)))
	_lbl_stats.text = "رتبه: %s  •  دقت: %s٪  •  بهترین برد پیاپی: %s  •  تک‌ضرب: %s" % [
		GameData.get_rank_title(),
		GameData.to_persian_digits(pct),
		GameData.to_persian_digits(GameData.best_streak),
		GameData.to_persian_digits(GameData.total_direct_hits),
	]
	_lbl_tut_progress.text = "پیشرفت آموزش‌ها: %s/۵۰ گل‌گیری  |  %s/۵۰ استادی" % [
		GameData.to_persian_digits(GameData.learned_golgiri.size()),
		GameData.to_persian_digits(GameData.learned_ostad.size()),
	]
