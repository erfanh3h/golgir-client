class_name TutorialsView
extends Control

## Rich offline encyclopedia containing ALL 50 Gol-giri tips AND ALL 50 Ostad tips,
## with category filters, search bar, learned checkboxes, and detailed breakdown panel!

signal back_to_menu

var _is_ostad_tab: bool = false
var _selected_category: String = "همه"
var _search_query: String = ""
var _selected_tip: Dictionary = {}

var _btn_tab_gol: Button
var _btn_tab_ostad: Button
var _lbl_progress: Label
var _cat_box: HBoxContainer
var _search_edit: LineEdit
var _list_vbox: VBoxContainer
var _detail_title: Label
var _detail_meta: Label
var _detail_body: RichTextLabel
var _btn_learned: Button

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_ui()

func open_tab(is_ostad: bool) -> void:
	_is_ostad_tab = is_ostad
	_selected_category = "همه"
	_search_query = ""
	if _search_edit != null:
		_search_edit.text = ""
	_refresh_tabs()
	_rebuild_categories()
	_rebuild_list()

func _build_ui() -> void:
	# Soft dark overlay over teahouse background
	var bg := TextureRect.new()
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var tex_path := "res://assets/textures/teahouse_bg.jpg"
	if ResourceLoader.exists(tex_path):
		bg.texture = load(tex_path)
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.modulate = Color(0.45, 0.38, 0.34, 1.0)
	add_child(bg)

	var shade := ColorRect.new()
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.color = Color(0.06, 0.036, 0.028, 0.72)
	add_child(shade)

	var root_m := MarginContainer.new()
	root_m.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root_m.add_theme_constant_override("margin_left", 24)
	root_m.add_theme_constant_override("margin_right", 24)
	root_m.add_theme_constant_override("margin_top", 18)
	root_m.add_theme_constant_override("margin_bottom", 18)
	add_child(root_m)

	var main_vb := VBoxContainer.new()
	main_vb.add_theme_constant_override("separation", 12)
	root_m.add_child(main_vb)

	# Header Row
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 12)
	main_vb.add_child(header)

	var btn_back := Button.new()
	btn_back.text = "← بازگشت به منو"
	UITheme.style_button(btn_back, false, UITheme.COL_GOLD_DIM, 10, 14)
	btn_back.pressed.connect(func():
		SoundFX.play("ui_click")
		back_to_menu.emit()
	)
	header.add_child(btn_back)

	_btn_tab_gol = Button.new()
	_btn_tab_gol.text = "🎯 ۵۰ تکنیک گل‌گیری"
	_btn_tab_gol.pressed.connect(func():
		SoundFX.play("ui_click")
		open_tab(false)
	)
	header.add_child(_btn_tab_gol)

	_btn_tab_ostad = Button.new()
	_btn_tab_ostad.text = "👑 ۵۰ تکنیک استاد حرفه‌ای شدن"
	_btn_tab_ostad.pressed.connect(func():
		SoundFX.play("ui_click")
		open_tab(true)
	)
	header.add_child(_btn_tab_ostad)

	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(sp)

	_lbl_progress = UITheme.make_label("۰ / ۵۰ آموخته شده", 15, UITheme.COL_GOLD_BRIGHT, true, HORIZONTAL_ALIGNMENT_LEFT)
	header.add_child(_lbl_progress)

	# Search & Category Filter Row
	var filter_panel := PanelContainer.new()
	filter_panel.add_theme_stylebox_override("panel", UITheme.make_panel_style(UITheme.COL_PANEL_SOFT, UITheme.COL_GOLD_DIM, 12, 1))
	main_vb.add_child(filter_panel)
	var fm := MarginContainer.new()
	fm.add_theme_constant_override("margin_left", 14)
	fm.add_theme_constant_override("margin_right", 14)
	fm.add_theme_constant_override("margin_top", 8)
	fm.add_theme_constant_override("margin_bottom", 8)
	filter_panel.add_child(fm)

	var fvb := VBoxContainer.new()
	fvb.add_theme_constant_override("separation", 8)
	fm.add_child(fvb)

	var srow := HBoxContainer.new()
	srow.add_theme_constant_override("separation", 10)
	fvb.add_child(srow)
	_search_edit = LineEdit.new()
	_search_edit.placeholder_text = "جستجو در عنوان، متن یا نکته (مثلاً: شست، ابرو، بلوف، مردمک...)"
	_search_edit.text_direction = Control.TEXT_DIRECTION_RTL
	_search_edit.alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_search_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_search_edit.add_theme_font_override("font", UITheme.font_regular())
	_search_edit.add_theme_font_size_override("font_size", 14)
	_search_edit.add_theme_stylebox_override("normal", UITheme.make_panel_style(Color(0.08, 0.052, 0.04, 0.95), UITheme.COL_GOLD_DIM, 8, 1))
	_search_edit.add_theme_color_override("font_color", UITheme.COL_TEXT)
	_search_edit.add_theme_color_override("font_placeholder_color", UITheme.COL_TEXT_MUTED)
	_search_edit.text_changed.connect(func(txt: String):
		_search_query = txt.strip_edges()
		_rebuild_list()
	)
	srow.add_child(_search_edit)

	var cat_scroll := ScrollContainer.new()
	cat_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	cat_scroll.custom_minimum_size = Vector2(0, 38)
	fvb.add_child(cat_scroll)
	_cat_box = HBoxContainer.new()
	_cat_box.add_theme_constant_override("separation", 8)
	cat_scroll.add_child(_cat_box)

	# Content Split: Left Detail Pane + Right Tip Cards List
	var split := HBoxContainer.new()
	split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	split.add_theme_constant_override("separation", 14)
	main_vb.add_child(split)

	# Detail Reader Panel
	var det_panel := PanelContainer.new()
	det_panel.add_theme_stylebox_override("panel", UITheme.make_panel_style(UITheme.COL_PANEL, UITheme.COL_GOLD_DIM, 14, 2))
	det_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	det_panel.size_flags_stretch_ratio = 1.25
	split.add_child(det_panel)

	var dm := MarginContainer.new()
	dm.add_theme_constant_override("margin_left", 22)
	dm.add_theme_constant_override("margin_right", 22)
	dm.add_theme_constant_override("margin_top", 18)
	dm.add_theme_constant_override("margin_bottom", 18)
	det_panel.add_child(dm)

	var dvb := VBoxContainer.new()
	dvb.add_theme_constant_override("separation", 12)
	dm.add_child(dvb)

	_detail_title = UITheme.make_label("یک نکته را انتخاب کنید", 22, UITheme.COL_GOLD_BRIGHT, true, HORIZONTAL_ALIGNMENT_RIGHT)
	_detail_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dvb.add_child(_detail_title)

	_detail_meta = UITheme.make_label("", 13, UITheme.COL_TURQUOISE.lightened(0.25), true, HORIZONTAL_ALIGNMENT_RIGHT)
	dvb.add_child(_detail_meta)

	var sep := HSeparator.new()
	dvb.add_child(sep)

	var dscroll := ScrollContainer.new()
	dscroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	dvb.add_child(dscroll)
	_detail_body = UITheme.make_rtl_richtext(15, UITheme.COL_TEXT)
	_detail_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dscroll.add_child(_detail_body)

	_btn_learned = Button.new()
	_btn_learned.text = "✓ علامت به‌عنوان یادگرفته شده"
	UITheme.style_button(_btn_learned, false, UITheme.COL_EMERALD, 10, 15)
	_btn_learned.pressed.connect(_on_toggle_learned)
	dvb.add_child(_btn_learned)

	# List Panel
	var list_panel := PanelContainer.new()
	list_panel.add_theme_stylebox_override("panel", UITheme.make_panel_style(UITheme.COL_PANEL_SOFT, UITheme.COL_GOLD_DIM, 14, 1))
	list_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list_panel.size_flags_stretch_ratio = 1.0
	split.add_child(list_panel)

	var lm := MarginContainer.new()
	lm.add_theme_constant_override("margin_left", 10)
	lm.add_theme_constant_override("margin_right", 10)
	lm.add_theme_constant_override("margin_top", 10)
	lm.add_theme_constant_override("margin_bottom", 10)
	list_panel.add_child(lm)

	var lscroll := ScrollContainer.new()
	lscroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	lm.add_child(lscroll)

	_list_vbox = VBoxContainer.new()
	_list_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list_vbox.add_theme_constant_override("separation", 6)
	lscroll.add_child(_list_vbox)

	open_tab(false)

func _current_tips() -> Array:
	return GameData.ostad_tips if _is_ostad_tab else GameData.golgiri_tips

func _refresh_tabs() -> void:
	UITheme.style_button(_btn_tab_gol, not _is_ostad_tab, UITheme.COL_GOLD, 10, 15)
	UITheme.style_button(_btn_tab_ostad, _is_ostad_tab, UITheme.COL_TURQUOISE, 10, 15)
	var learned_count: int = GameData.learned_ostad.size() if _is_ostad_tab else GameData.learned_golgiri.size()
	var total_count: int = _current_tips().size()
	_lbl_progress.text = "آموخته شده: %s از %s" % [GameData.to_persian_digits(learned_count), GameData.to_persian_digits(total_count)]

func _rebuild_categories() -> void:
	for c in _cat_box.get_children():
		c.queue_free()
	var cats: Array[String] = ["همه"]
	for t in _current_tips():
		var cat: String = t.get("category", "")
		if cat != "" and not cats.has(cat):
			cats.append(cat)
	for cat in cats:
		var b := Button.new()
		b.text = cat
		UITheme.style_button(b, cat == _selected_category, UITheme.COL_TURQUOISE if _is_ostad_tab else UITheme.COL_GOLD, 16, 12)
		b.pressed.connect(func():
			SoundFX.play("ui_click", -8.0)
			_selected_category = cat
			_rebuild_categories()
			_rebuild_list()
		)
		_cat_box.add_child(b)

func _rebuild_list() -> void:
	for c in _list_vbox.get_children():
		c.queue_free()
	var filtered: Array = []
	for t in _current_tips():
		if _selected_category != "همه" and t.get("category", "") != _selected_category:
			continue
		if _search_query != "":
			var hay := "%s %s %s %s" % [t.get("title",""), t.get("short_hint",""), t.get("detail",""), t.get("category","")]
			if hay.findn(_search_query) < 0:
				continue
		filtered.append(t)

	for t in filtered:
		var tip: Dictionary = t
		var tid: int = int(tip.get("id", 0))
		var learned := GameData.is_learned(_is_ostad_tab, tid)
		var btn := Button.new()
		var mark := "✓ " if learned else ""
		btn.text = "%s%s. %s" % [mark, GameData.to_persian_digits(tid), tip.get("title", "")]
		btn.alignment = HORIZONTAL_ALIGNMENT_RIGHT
		btn.clip_text = true
		var is_sel: bool = (_selected_tip.get("id", -1) == tid and str(_selected_tip.get("title", "")) == str(tip.get("title", "")))
		var acc := UITheme.COL_EMERALD if learned else (UITheme.COL_TURQUOISE if _is_ostad_tab else UITheme.COL_GOLD)
		UITheme.style_button(btn, is_sel, acc, 8, 13)
		btn.pressed.connect(func():
			SoundFX.play("ui_click", -8.0)
			_select_tip(tip)
			_rebuild_list()
		)
		_list_vbox.add_child(btn)

	if filtered.size() > 0:
		var still_exists := false
		for t in filtered:
			if int(t.get("id", -1)) == int(_selected_tip.get("id", -2)) and str(t.get("title", "")) == str(_selected_tip.get("title", "")):
				still_exists = true
				break
		if not still_exists:
			_select_tip(filtered[0])
	else:
		_detail_title.text = "نتیجه‌ای پیدا نشد"
		_detail_meta.text = ""
		_detail_body.text = "عبارت جستجو یا دسته‌بندی را تغییر دهید."
		_btn_learned.visible = false

func _select_tip(tip: Dictionary) -> void:
	_selected_tip = tip
	var tid: int = int(tip.get("id", 0))
	var d_names := ["مبتدی", "حرفه‌ای", "استاد بزرگ"]
	var diff_str: String = d_names[clampi(int(tip.get("difficulty", 1)) - 1, 0, 2)]
	_detail_title.text = "%s. %s" % [GameData.to_persian_digits(tid), tip.get("title", "")]
	_detail_meta.text = "دسته: %s   •   سطح: %s" % [tip.get("category", ""), diff_str]

	var lines: Array[String] = []
	lines.append("[b][color=#f7d87a]خلاصه سریع:[/color][/b]\n%s\n" % tip.get("short_hint", ""))
	lines.append("[b][color=#66d4cf]توضیح کامل:[/color][/b]\n%s\n" % tip.get("detail", ""))
	if _is_ostad_tab:
		lines.append("[b][color=#f08a7a]چطور این ترفند را لو بدهیم (ضدترفند گل‌گیر):[/color][/b]\n%s\n" % tip.get("how_to_spot", ""))
		lines.append("[b][color=#9bd688]تمرین عملی:[/color][/b]\n%s" % tip.get("practice_drill", ""))
	else:
		lines.append("[b][color=#f08a7a]نکته طلایی / هشدار استاد:[/color][/b]\n%s" % tip.get("counter_note", ""))
	_detail_body.text = "\n".join(lines)

	var learned := GameData.is_learned(_is_ostad_tab, tid)
	_btn_learned.visible = true
	_btn_learned.text = "✓ آموخته شده (برای برداشتن کلیک کن)" if learned else "علامت‌زدن به‌عنوان آموخته شده"
	UITheme.style_button(_btn_learned, learned, UITheme.COL_EMERALD, 10, 15)

func _on_toggle_learned() -> void:
	if _selected_tip.is_empty():
		return
	SoundFX.play("ui_click")
	GameData.toggle_learned(_is_ostad_tab, int(_selected_tip.get("id", 0)))
	_refresh_tabs()
	_select_tip(_selected_tip)
	_rebuild_list()
