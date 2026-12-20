class_name GameplayView
extends Control

## Hybrid Gol ya Pooch Gameplay Screen:
## - Keeps our exact painted 2D Persian teahouse & walnut table background (teahouse_bg.jpg)!
## - Renders 3 FULL articulated 3D human characters (Farhad, Ustad Kamal, Sasan) in a transparent
##   SubViewport directly over the painted scene with matched warm lantern lighting!
## - Exact authentic opening flow:
##     1. Master passes (or fakes!) to Left (Farhad)
##     2. Master passes (or fakes!) to Right (Sasan)
##     3. Right (Sasan) performs 3D khali-bazi
##     4. Left (Farhad) performs 3D khali-bazi
##     5. Master (Kamal) performs 3D khali-bazi
##     6. Player inspects & plays!
## - Person-targeted khali-bazi: click a PERSON in khali-bazi mode to make them perform 3D khali-bazi
##   and reveal one empty hand (or lose if their only closed hand holds the Gol)!

signal back_to_menu
signal open_tutorials(is_ostad: bool)

enum Phase { IDLE, SHUFFLE, INSPECT, ANIM_KHALI, REVEAL }
enum Tool { GUESS_GOL, CALL_POOCH, PROBE }

# 2D painted background (stays 100% 2D!)
var _bg_rect: TextureRect
var _overlay_2d: Control

# Transparent 3D Viewport holding ONLY the 3 sculpted 3D characters + lights + camera!
var _vp_container: SubViewportContainer
var _vp: SubViewport
var _world_3d: Node3D
var _camera: Camera3D
var _rigs: Array[Char3DRig] = []

# Smooth 3D camera state
var _cam_home_pos := Vector3(0.0, 0.72, 2.34)
var _cam_home_look := Vector3(0.0, 0.24, 0.04)
var _cam_cur_pos := Vector3(0.0, 0.72, 2.34)
var _cam_cur_look := Vector3(0.0, 0.24, 0.04)
var _zoom_active: bool = false
var _zoom_target_pos := Vector3(0.0, 0.72, 2.34)
var _zoom_target_look := Vector3(0.0, 0.24, 0.04)

# Gameplay state
var _phase: Phase = Phase.IDLE
var _tool: Tool = Tool.GUESS_GOL
var _round_num: int = 0
var _player_score: int = 0
var _ostad_score: int = 0
var _pooch_left: int = 3
var _pooch_used: int = 0
var _probes_left: int = 2
var _round_data: Dictionary = {}
var _opening_tween: Tween
var _hovered_char: int = -1
var _hovered_side: int = -1

# HUD controls
var _top_bar: PanelContainer
var _bot_bar: PanelContainer
var _lbl_round: Label
var _lbl_score: Label
var _lbl_streak: Label
var _lbl_pooch: Label
var _lbl_status: Label
var _lbl_probe_feedback: Label
var _btn_gol: Button
var _btn_pooch: Button
var _btn_probe: Button
var _btn_zoom: Button
var _btn_hint: Button
var _hint_panel: PanelContainer
var _hint_text: RichTextLabel
var _result_panel: PanelContainer
var _result_title: Label
var _result_body: RichTextLabel
var _btn_next: Button
var _mode_badge: Label
var _shahgol_banner: PanelContainer

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_bg_and_3d_layer()
	_build_overlay_and_hud()

func start_session() -> void:
	_round_num = 0
	_player_score = 0
	_ostad_score = 0
	_hint_panel.visible = false
	_result_panel.visible = false
	_update_mode_badge()
	_start_next_round()

func _build_bg_and_3d_layer() -> void:
	# 1. Exact painted 2D Persian teahouse & walnut table background!
	_bg_rect = TextureRect.new()
	_bg_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_bg_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tex_path := "res://assets/textures/teahouse_bg.jpg"
	if ResourceLoader.exists(tex_path):
		_bg_rect.texture = load(tex_path)
	_bg_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_bg_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	add_child(_bg_rect)

	# 2. Transparent 3D SubViewport layered directly OVER the painted background!
	_vp_container = SubViewportContainer.new()
	_vp_container.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_vp_container.stretch = true
	_vp_container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_vp_container)

	_vp = SubViewport.new()
	_vp.size = Vector2i(1280, 720)
	_vp.transparent_bg = true
	_vp.own_world_3d = true
	_vp.msaa_3d = Viewport.MSAA_4X
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_vp_container.add_child(_vp)

	_world_3d = Node3D.new()
	_vp.add_child(_world_3d)

	# Soft warm studio-matched WorldEnvironment (calibrated — zero blowout!)
	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.84, 0.72, 0.58)
	env.ambient_light_energy = 0.28
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	var we := WorldEnvironment.new()
	we.environment = env
	_world_3d.add_child(we)

	# Camera positioned straight across the table matching the painted perspective!
	_camera = Camera3D.new()
	_camera.fov = 38.0
	_camera.near = 0.05
	_camera.far = 30.0
	_camera.position = _cam_home_pos
	_world_3d.add_child(_camera)
	_camera.look_at(_cam_home_look, Vector3.UP)

	# Matched warm hanging lantern OmniLight3Ds (gentle warm glow matching painted lanterns!)
	var lan_l := OmniLight3D.new()
	lan_l.position = Vector3(-1.15, 1.48, 0.75)
	lan_l.light_color = Color(1.0, 0.84, 0.62)
	lan_l.light_energy = 0.48
	lan_l.omni_range = 5.5
	_world_3d.add_child(lan_l)

	var lan_r := OmniLight3D.new()
	lan_r.position = Vector3(1.15, 1.48, 0.75)
	lan_r.light_color = Color(1.0, 0.84, 0.62)
	lan_r.light_energy = 0.48
	lan_r.omni_range = 5.5
	_world_3d.add_child(lan_r)

	# Key directional light from slightly above-front-left for natural 3D face & knuckle sculpting!
	var key := DirectionalLight3D.new()
	key.light_color = Color(1.0, 0.96, 0.90)
	key.light_energy = 0.68
	key.rotation_degrees = Vector3(-28, 22, 0)
	key.shadow_enabled = false
	_world_3d.add_child(key)

	# Subtle cool turquoise-teal back rim light matching the tiled teahouse walls!
	var rim := DirectionalLight3D.new()
	rim.light_color = Color(0.52, 0.84, 0.88)
	rim.light_energy = 0.28
	rim.rotation_degrees = Vector3(-20, 162, 0)
	_world_3d.add_child(rim)

	# 3 Full 3D Characters seated NATURALLY behind the exact back edge of the walnut table!
	var configs := [
		{"idx": 0, "pos": Vector3(-0.68, -0.39, -0.22), "rot_y": 0.14},
		{"idx": 1, "pos": Vector3(0.0, -0.37, -0.16), "rot_y": 0.0},
		{"idx": 2, "pos": Vector3(0.68, -0.39, -0.22), "rot_y": -0.14},
	]
	for cfg in configs:
		var rig := Char3DRig.new()
		rig.char_idx = cfg["idx"]
		rig.position = cfg["pos"]
		rig.rotation.y = cfg["rot_y"]
		_world_3d.add_child(rig)
		_rigs.append(rig)

	# Seamless 3D Table Depth Occluder (keeps 2D teahouse_bg.jpg untouched while masking cut waists
	# cleanly BEHIND the painted walnut tabletop so all 3 characters truly sit BEHIND the table!)
	var occ_shader := load("res://shaders/table_occluder.gdshader")
	if occ_shader != null and _bg_rect.texture != null:
		var occ_mat := ShaderMaterial.new()
		occ_mat.shader = occ_shader
		occ_mat.set_shader_parameter("bg_tex", _bg_rect.texture)
		var occ_mesh := BoxMesh.new()
		occ_mesh.size = Vector3(4.2, 0.50, 0.90)
		var occ := MeshInstance3D.new()
		occ.mesh = occ_mesh
		occ.material_override = occ_mat
		# Top face sits EXACTLY at the back edge of the painted walnut table (y_screen ≈ 528px)!
		occ.position = Vector3(0.0, -0.47, 0.30)
		_world_3d.add_child(occ)

func _build_overlay_and_hud() -> void:
	# 2D projected overlay for crisp Persian nameplates, speech bubbles, pooch seals & reveal ring
	_overlay_2d = Control.new()
	_overlay_2d.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_overlay_2d.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay_2d.draw.connect(_draw_3d_overlays)
	add_child(_overlay_2d)

	# Top bar
	_top_bar = PanelContainer.new()
	_top_bar.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color(0.08, 0.048, 0.036, 0.88), UITheme.COL_GOLD_DIM, 0, 1))
	_top_bar.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_top_bar.offset_bottom = 58
	add_child(_top_bar)

	var tm := MarginContainer.new()
	tm.add_theme_constant_override("margin_left", 18)
	tm.add_theme_constant_override("margin_right", 18)
	tm.add_theme_constant_override("margin_top", 6)
	tm.add_theme_constant_override("margin_bottom", 6)
	_top_bar.add_child(tm)

	var thb := HBoxContainer.new()
	thb.add_theme_constant_override("separation", 18)
	thb.alignment = BoxContainer.ALIGNMENT_CENTER
	tm.add_child(thb)

	var btn_back := Button.new()
	btn_back.text = "← منوی اصلی"
	UITheme.style_button(btn_back, false, UITheme.COL_GOLD_DIM, 8, 14)
	btn_back.pressed.connect(func():
		SoundFX.play("ui_click")
		DisplayServer.cursor_set_shape(DisplayServer.CURSOR_ARROW)
		_reset_zoom()
		back_to_menu.emit()
	)
	thb.add_child(btn_back)

	_mode_badge = UITheme.make_label("حالت آموزشی", 13, UITheme.COL_TURQUOISE.lightened(0.25), true, HORIZONTAL_ALIGNMENT_CENTER)
	thb.add_child(_mode_badge)

	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	thb.add_child(sp)

	_lbl_pooch = UITheme.make_label("خالی‌بازی: ۳", 15, UITheme.COL_TEXT, true, HORIZONTAL_ALIGNMENT_CENTER)
	thb.add_child(_lbl_pooch)
	_lbl_streak = UITheme.make_label("پیاپی: ۰", 15, UITheme.COL_TURQUOISE.lightened(0.25), true, HORIZONTAL_ALIGNMENT_CENTER)
	thb.add_child(_lbl_streak)
	_lbl_score = UITheme.make_label("شما: ۰ | استاد: ۰", 16, UITheme.COL_GOLD_BRIGHT, true, HORIZONTAL_ALIGNMENT_CENTER)
	thb.add_child(_lbl_score)
	_lbl_round = UITheme.make_label("دست ۱", 16, UITheme.COL_TEXT, true, HORIZONTAL_ALIGNMENT_CENTER)
	thb.add_child(_lbl_round)

	# Status ribbon centered just under top bar
	var st_wrap := CenterContainer.new()
	st_wrap.set_anchors_preset(Control.PRESET_TOP_WIDE)
	st_wrap.offset_top = 64
	st_wrap.offset_bottom = 104
	st_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(st_wrap)

	var st_panel := PanelContainer.new()
	st_panel.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color(0.10, 0.062, 0.046, 0.88), UITheme.COL_GOLD_DIM, 20, 1))
	st_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	st_wrap.add_child(st_panel)
	var sm := MarginContainer.new()
	sm.add_theme_constant_override("margin_left", 22)
	sm.add_theme_constant_override("margin_right", 22)
	sm.add_theme_constant_override("margin_top", 5)
	sm.add_theme_constant_override("margin_bottom", 5)
	st_panel.add_child(sm)
	_lbl_status = UITheme.make_label("در حال آماده‌سازی...", 16, UITheme.COL_GOLD_BRIGHT, true, HORIZONTAL_ALIGNMENT_CENTER)
	sm.add_child(_lbl_status)

	# Shah-Gol special banner
	_shahgol_banner = PanelContainer.new()
	_shahgol_banner.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color(0.45, 0.08, 0.08, 0.92), Color(1.0, 0.78, 0.25, 0.95), 14, 2))
	_shahgol_banner.position = Vector2(510, 108)
	_shahgol_banner.visible = false
	_shahgol_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sgm := MarginContainer.new()
	sgm.add_theme_constant_override("margin_left", 18)
	sgm.add_theme_constant_override("margin_right", 18)
	sgm.add_theme_constant_override("margin_top", 4)
	sgm.add_theme_constant_override("margin_bottom", 4)
	_shahgol_banner.add_child(sgm)
	sgm.add_child(UITheme.make_label("★ دست شاه‌گل — امتیاز دوبرابر! ★", 15, UITheme.COL_GOLD_BRIGHT, true, HORIZONTAL_ALIGNMENT_CENTER))
	add_child(_shahgol_banner)

	# Bottom action tools bar
	_bot_bar = PanelContainer.new()
	_bot_bar.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color(0.08, 0.048, 0.036, 0.92), UITheme.COL_GOLD_DIM, 0, 1))
	_bot_bar.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_bot_bar.offset_top = -72
	add_child(_bot_bar)

	var bm := MarginContainer.new()
	bm.add_theme_constant_override("margin_left", 16)
	bm.add_theme_constant_override("margin_right", 16)
	bm.add_theme_constant_override("margin_top", 9)
	bm.add_theme_constant_override("margin_bottom", 9)
	_bot_bar.add_child(bm)

	var bhb := HBoxContainer.new()
	bhb.alignment = BoxContainer.ALIGNMENT_CENTER
	bhb.add_theme_constant_override("separation", 12)
	bm.add_child(bhb)

	_btn_gol = Button.new()
	_btn_gol.text = "🎯 حدس گل (انتخاب دست)"
	_btn_gol.pressed.connect(func(): _set_tool(Tool.GUESS_GOL))
	bhb.add_child(_btn_gol)

	_btn_pooch = Button.new()
	_btn_pooch.text = "✋ خالی‌بازی (۳)"
	_btn_pooch.pressed.connect(func(): _set_tool(Tool.CALL_POOCH))
	bhb.add_child(_btn_pooch)

	_btn_probe = Button.new()
	_btn_probe.text = "💬 آزمون روانی (۲)"
	_btn_probe.pressed.connect(func(): _set_tool(Tool.PROBE))
	bhb.add_child(_btn_probe)

	_btn_zoom = Button.new()
	_btn_zoom.text = "🔍 ذره‌بین ۳بعدی (کلیک‌راست)"
	_btn_zoom.pressed.connect(func():
		SoundFX.play("ui_click")
		if _zoom_active:
			_reset_zoom()
		else:
			_zoom_to_char(1, true)
		_refresh_tool_buttons()
	)
	bhb.add_child(_btn_zoom)

	_btn_hint = Button.new()
	_btn_hint.text = "💡 سرنخ‌های این دست"
	_btn_hint.pressed.connect(func():
		SoundFX.play("ui_click")
		_hint_panel.visible = not _hint_panel.visible
	)
	UITheme.style_button(_btn_hint, false, UITheme.COL_TURQUOISE, 10, 14)
	bhb.add_child(_btn_hint)

	# Hover / probe feedback strip
	_lbl_probe_feedback = UITheme.make_label("", 15, UITheme.COL_TURQUOISE.lightened(0.35), true, HORIZONTAL_ALIGNMENT_CENTER)
	_lbl_probe_feedback.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_lbl_probe_feedback.offset_top = -102
	_lbl_probe_feedback.offset_bottom = -74
	_lbl_probe_feedback.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_lbl_probe_feedback)

	# Compact Hint Drawer (closed by default so all 3 faces are unobstructed!)
	_hint_panel = PanelContainer.new()
	_hint_panel.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color(0.09, 0.062, 0.052, 0.93), UITheme.COL_TURQUOISE, 12, 2))
	_hint_panel.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_hint_panel.offset_left = -350
	_hint_panel.offset_right = -14
	_hint_panel.offset_top = 112
	_hint_panel.offset_bottom = 250
	_hint_panel.visible = false
	var hm := MarginContainer.new()
	hm.add_theme_constant_override("margin_left", 14)
	hm.add_theme_constant_override("margin_right", 14)
	hm.add_theme_constant_override("margin_top", 8)
	hm.add_theme_constant_override("margin_bottom", 8)
	_hint_panel.add_child(hm)
	var hvb := VBoxContainer.new()
	hvb.add_theme_constant_override("separation", 4)
	hm.add_child(hvb)
	var hhdr := HBoxContainer.new()
	hvb.add_child(hhdr)
	var hclose := Button.new()
	hclose.text = "✕"
	UITheme.style_button(hclose, false, UITheme.COL_TURQUOISE, 6, 11)
	hclose.pressed.connect(func(): _hint_panel.visible = false)
	hhdr.add_child(hclose)
	var hlbl := UITheme.make_label("نشانه‌های فعال در این دست:", 13, UITheme.COL_TURQUOISE.lightened(0.3), true)
	hlbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hhdr.add_child(hlbl)
	_hint_text = UITheme.make_rtl_richtext(12, UITheme.COL_TEXT)
	_hint_text.custom_minimum_size = Vector2(300, 82)
	hvb.add_child(_hint_text)
	add_child(_hint_panel)

	# Post-round Breakdown Panel
	_result_panel = PanelContainer.new()
	_result_panel.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color(0.095, 0.058, 0.044, 0.95), UITheme.COL_GOLD, 16, 2))
	_result_panel.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_result_panel.offset_left = 150
	_result_panel.offset_right = -150
	_result_panel.offset_top = 60
	_result_panel.offset_bottom = 296
	_result_panel.visible = false
	var rm := MarginContainer.new()
	rm.add_theme_constant_override("margin_left", 22)
	rm.add_theme_constant_override("margin_right", 22)
	rm.add_theme_constant_override("margin_top", 12)
	rm.add_theme_constant_override("margin_bottom", 12)
	_result_panel.add_child(rm)
	var rvb := VBoxContainer.new()
	rvb.add_theme_constant_override("separation", 8)
	rm.add_child(rvb)

	_result_title = UITheme.make_label("", 22, UITheme.COL_GOLD_BRIGHT, true, HORIZONTAL_ALIGNMENT_CENTER)
	rvb.add_child(_result_title)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rvb.add_child(scroll)
	_result_body = UITheme.make_rtl_richtext(14, UITheme.COL_TEXT)
	_result_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_result_body)

	var btn_row := HBoxContainer.new()
	btn_row.alignment = BoxContainer.ALIGNMENT_CENTER
	btn_row.add_theme_constant_override("separation", 14)
	rvb.add_child(btn_row)

	var btn_tut := Button.new()
	btn_tut.text = "📘 مرور در آموزش‌ها"
	UITheme.style_button(btn_tut, false, UITheme.COL_TURQUOISE, 10, 15)
	btn_tut.pressed.connect(func():
		SoundFX.play("ui_click")
		open_tutorials.emit(false)
	)
	btn_row.add_child(btn_tut)

	_btn_next = Button.new()
	_btn_next.text = "دست بعدی ←"
	UITheme.style_button(_btn_next, true, UITheme.COL_GOLD, 10, 16)
	_btn_next.pressed.connect(func():
		SoundFX.play("ui_click")
		_start_next_round()
	)
	btn_row.add_child(_btn_next)
	add_child(_result_panel)

	_refresh_tool_buttons()

# ==============================================================================
# 2D CRISP PERSIAN OVERLAYS PROJECTED FROM 3D POSITIONS
# ==============================================================================

func _draw_3d_overlays() -> void:
	if _camera == null or _rigs.is_empty():
		return
	var f_bold := UITheme.font_bold()

	for i in range(_rigs.size()):
		var rig: Char3DRig = _rigs[i]

		# Subtle brass-styled nameplate neatly tucked at upper chest (zero overlap with wrists/fists!)
		var np3 := rig.to_global(Vector3(0, 0.30, 0.14))
		if not _camera.is_position_behind(np3):
			var sp := _camera.unproject_position(np3)
			var w := 112.0 if rig.is_master else 96.0
			var rect := Rect2(sp.x - w * 0.5, sp.y - 12, w, 24)
			var bg := Color(0.13, 0.068, 0.048, 0.90) if rig.is_master else Color(0.09, 0.064, 0.052, 0.84)
			var brd := Color(0.24, 0.88, 0.86, 0.95) if rig.body_hovered else (UITheme.COL_GOLD if rig.is_master else UITheme.COL_GOLD_DIM)
			_overlay_2d.draw_rect(rect, bg, true)
			_overlay_2d.draw_rect(rect, brd, false, 2.0 if (rig.is_master or rig.body_hovered) else 1.2)
			_overlay_2d.draw_string(f_bold, Vector2(rect.position.x, sp.y + 5), rig.display_name, HORIZONTAL_ALIGNMENT_CENTER, int(w), 13, UITheme.COL_GOLD_BRIGHT if rig.is_master else UITheme.COL_TEXT)

		# Pooch seals under eliminated open hands
		for s in range(2):
			if rig.hand_eliminated[s] and not rig.hand_has_gol[s]:
				var hp3 := rig.get_hand_world_center(s) + Vector3(0, -0.02, 0.10)
				if not _camera.is_position_behind(hp3):
					var p2 := _camera.unproject_position(hp3)
					var pr := Rect2(p2.x - 24, p2.y - 11, 48, 22)
					_overlay_2d.draw_rect(pr, Color(0.14, 0.10, 0.08, 0.92), true)
					_overlay_2d.draw_rect(pr, Color(0.72, 0.60, 0.45, 0.60), false, 1.2)
					_overlay_2d.draw_string(f_bold, Vector2(pr.position.x, p2.y + 5), "پوچ", HORIZONTAL_ALIGNMENT_CENTER, 48, 13, Color(0.90, 0.80, 0.66, 0.95))

		# Face golden reveal ring
		if rig.debug_mark_face:
			var fp3 := rig.get_head_world_center()
			if not _camera.is_position_behind(fp3):
				var f2 := _camera.unproject_position(fp3)
				var rad := 56.0 + sin(Time.get_ticks_msec() * 0.006) * 4.0
				_overlay_2d.draw_arc(f2, rad, 0, TAU, 40, Color(1.0, 0.84, 0.28, 0.90), 3.0, true)

		# Speech bubble above 3D head
		if rig.speech_alpha > 0.02 and rig.speech_text != "":
			var sp3 := rig.get_head_world_center() + Vector3(0, 0.22, 0)
			if not _camera.is_position_behind(sp3):
				var s2 := _camera.unproject_position(sp3)
				var tw := minf(270.0, f_bold.get_string_size(rig.speech_text, HORIZONTAL_ALIGNMENT_CENTER, -1, 13).x + 28.0)
				var bw := maxf(130.0, tw)
				var br := Rect2(s2.x - bw * 0.5, s2.y - 18, bw, 36)
				_overlay_2d.draw_rect(br, Color(0.11, 0.07, 0.05, 0.94 * rig.speech_alpha), true)
				_overlay_2d.draw_rect(br, UITheme.COL_GOLD * Color(1, 1, 1, rig.speech_alpha), false, 2.0)
				_overlay_2d.draw_string(f_bold, Vector2(br.position.x + 8, s2.y + 5), rig.speech_text, HORIZONTAL_ALIGNMENT_CENTER, int(bw - 16), 13, UITheme.COL_GOLD_BRIGHT * Color(1, 1, 1, rig.speech_alpha))

# ==============================================================================
# AUTHENTIC 6-STEP PERSIAN GOL YA POOCH OPENING CHOREOGRAPHY!
# ==============================================================================

func _start_next_round() -> void:
	_round_num += 1
	_pooch_left = 3
	_pooch_used = 0
	_probes_left = 2
	_tool = Tool.GUESS_GOL
	_lbl_probe_feedback.text = ""
	_result_panel.visible = false
	_hint_panel.visible = false
	_clear_hovers()
	_reset_zoom()

	var is_shahgol := (_round_num % 5 == 0)
	_shahgol_banner.visible = is_shahgol

	_round_data = ClueEngine.generate_round(_rigs, GameData.difficulty, is_shahgol)
	_update_hud_labels()
	_populate_hint_drawer()

	_phase = Phase.SHUFFLE
	_refresh_tool_buttons()
	_run_authentic_opening_sequence()

func _run_authentic_opening_sequence() -> void:
	if _opening_tween != null and _opening_tween.is_valid():
		_opening_tween.kill()
	var spd := 1.0 if GameData.difficulty == 0 else (0.86 if GameData.difficulty == 1 else 0.72)
	var tw := create_tween()
	_opening_tween = tw

	# Step 1: اوستا → نفر چپ (فرهاد)
	tw.tween_callback(func():
		_lbl_status.text = "۱/۵: استاد کمال به سمت چپ (فرهاد) پخش می‌کنه... یا فیک می‌زنه!"
		SoundFX.play("shuffle_swish", -6.0, 0.96)
	)
	_append_pass_anim(tw, 1, 0, spd)

	# Step 2: اوستا → نفر راست (ساسان)
	tw.tween_callback(func():
		_lbl_status.text = "۲/۵: استاد کمال به سمت راست (ساسان) پخش می‌کنه... یا فیک می‌زنه!"
		SoundFX.play("shuffle_swish", -6.0, 1.06)
	)
	_append_pass_anim(tw, 1, 2, spd)

	# Step 3: خالی‌بازی نفر راست (ساسان)
	tw.tween_callback(func():
		_lbl_status.text = "۳/۵: خالی‌بازی ساسان (سمت راست)!"
	)
	_append_khali_bazi_anim(tw, 2, 1.05 * spd)

	# Step 4: خالی‌بازی نفر چپ (فرهاد)
	tw.tween_callback(func():
		_lbl_status.text = "۴/۵: خالی‌بازی فرهاد (سمت چپ)!"
	)
	_append_khali_bazi_anim(tw, 0, 1.05 * spd)

	# Step 5: خالی‌بازی خود اوستا (استاد کمال)
	tw.tween_callback(func():
		_lbl_status.text = "۵/۵: خالی‌بازی استاد کمال!"
	)
	_append_khali_bazi_anim(tw, 1, 1.15 * spd)

	# Step 6: Finish -> player guesses!
	tw.tween_callback(func():
		var gc: int = _round_data["gol_char"]
		var quiet_gol: bool = bool(_round_data.get("gol_drop_quiet", true))
		if quiet_gol:
			SoundFX.play("tap_soft", -8.0, 0.90)
		else:
			SoundFX.play("tap_firm", -10.0, 1.02)
		_phase = Phase.INSPECT
		_lbl_status.text = "حالا چهره، چشم، فک، مچ، شست و انگشت‌ها رو بررسی کن — گل دست کیه؟"
		_refresh_tool_buttons()
		var bq: String = _round_data.get("bluff_quote", "")
		if bq != "":
			_rigs[1].show_speech(bq, 3.6)
		if gc < 0:
			pass
	)

func _append_pass_anim(tw: Tween, from_idx: int, to_idx: int, spd: float) -> void:
	var side_dir := -1.0 if to_idx < from_idx else 1.0 # -1 toward Left (Farhad), +1 toward Right (Sasan)
	var pass_side := 0 if side_dir < 0 else 1
	var recv_side := 1 - pass_side
	var passer: Char3DRig = _rigs[from_idx]
	var recver: Char3DRig = _rigs[to_idx]

	tw.tween_method(func(v: float):
		var arc := sin(v * PI)
		passer.anim_body_yaw = side_dir * 0.22 * arc
		passer.anim_head_yaw = side_dir * 0.28 * arc
		passer.anim_torso_lean_x = side_dir * 0.09 * arc
		passer.set_hand_offset(pass_side, Vector3(side_dir * 0.20 * arc, 0.11 * arc, 0.02 * arc), Vector3(-0.10 * arc, 0.0, side_dir * 0.18 * arc))
		passer.set_hand_offset(recv_side, Vector3(side_dir * 0.07 * arc, 0.06 * arc, 0.01 * arc))

		recver.anim_body_yaw = -side_dir * 0.16 * arc
		recver.anim_head_yaw = -side_dir * 0.24 * arc
		recver.set_hand_offset(recv_side, Vector3(-side_dir * 0.16 * arc, 0.10 * arc, 0.02 * arc), Vector3(-0.08 * arc, 0.0, -side_dir * 0.14 * arc))
	, 0.0, 1.0, 0.85 * spd)
	tw.tween_callback(func():
		passer.anim_body_yaw = 0.0; passer.anim_head_yaw = 0.0; passer.anim_torso_lean_x = 0.0
		passer.set_hand_offset(0, Vector3.ZERO); passer.set_hand_offset(1, Vector3.ZERO)
		recver.anim_body_yaw = 0.0; recver.anim_head_yaw = 0.0
		recver.set_hand_offset(0, Vector3.ZERO); recver.set_hand_offset(1, Vector3.ZERO)
	)

func _append_khali_bazi_anim(tw: Tween, char_idx: int, duration: float) -> void:
	var rig: Char3DRig = _rigs[char_idx]
	tw.tween_callback(func(): SoundFX.play("shuffle_swish", -5.5, randf_range(0.92, 1.10)))
	tw.tween_method(func(v: float):
		var env := sin(v * PI) # smooth lift -> gentle rhythmic swap -> settle!
		var roll := sin(v * TAU * 2.0)
		var swap_x := sin(v * TAU * 1.5) * 0.038 * env
		var lift := 0.12 * env
		var clap := (0.068 + roll * 0.028) * env

		# Only animate hands that are still closed, keeping wrists natural & unbroken!
		if not rig.hand_eliminated[0]:
			rig.set_hand_offset(0, Vector3(clap + swap_x, lift + absf(roll) * 0.018 * env, -0.025 * env), Vector3(-0.12 * env, roll * 0.10 * env, -0.18 * env + roll * 0.14 * env))
		if not rig.hand_eliminated[1]:
			rig.set_hand_offset(1, Vector3(-clap - swap_x, lift - absf(roll) * 0.018 * env, -0.025 * env), Vector3(-0.12 * env, -roll * 0.10 * env, 0.18 * env - roll * 0.14 * env))
		rig.anim_torso_lean_x = sin(v * TAU) * 0.012 * env
		rig.anim_head_yaw = sin(v * TAU * 1.5) * 0.10 * env
	, 0.0, 1.0, duration)
	tw.tween_callback(func():
		rig.set_hand_offset(0, Vector3.ZERO); rig.set_hand_offset(1, Vector3.ZERO)
		rig.anim_torso_lean_x = 0.0; rig.anim_head_yaw = 0.0
		SoundFX.play("tap_firm", -10.5, randf_range(0.94, 1.06))
	)

# ==============================================================================
# TOOLS, PERSON-TARGETED KHALI-BAZI, RAYCAST CLICKING & ZOOM!
# ==============================================================================

func _update_mode_badge() -> void:
	var diff_names := ["مبتدی", "حرفه‌ای", "استاد بزرگ"]
	var mode_names := ["آموزشی با راهنما", "چالش گل‌گیری"]
	_mode_badge.text = "%s • سطح: %s" % [mode_names[clampi(GameData.mode, 0, 1)], diff_names[clampi(GameData.difficulty, 0, 2)]]
	_btn_hint.visible = (GameData.mode == 0)

func _set_tool(t: Tool) -> void:
	if t == Tool.CALL_POOCH and _pooch_left <= 0:
		return
	if t == Tool.PROBE and _probes_left <= 0:
		return
	_tool = t
	_clear_hovers()
	SoundFX.play("ui_click", -6.0)
	if t == Tool.CALL_POOCH:
		_lbl_status.text = "حالت خالی‌بازی: روی یکی از ۳ نفر کلیک کن تا خالی‌بازی بزنه!"
	elif t == Tool.PROBE:
		_lbl_status.text = "حالت آزمون روانی: روی یکی از دست‌ها کلیک کن تا ریزعبارت چهره رو ببینی!"
	else:
		_lbl_status.text = "حالت حدس گل: روی دستی که فکر می‌کنی گل توشه کلیک کن!"
	_refresh_tool_buttons()

func _refresh_tool_buttons() -> void:
	UITheme.style_button(_btn_gol, _tool == Tool.GUESS_GOL, UITheme.COL_GOLD, 10, 14)
	_btn_pooch.text = "✋ خالی‌بازی (%s)" % GameData.to_persian_digits(_pooch_left)
	_btn_pooch.disabled = (_pooch_left <= 0 or _phase != Phase.INSPECT)
	UITheme.style_button(_btn_pooch, _tool == Tool.CALL_POOCH, UITheme.COL_TURQUOISE, 10, 14)
	_btn_probe.text = "💬 آزمون روانی (%s)" % GameData.to_persian_digits(_probes_left)
	_btn_probe.disabled = (_probes_left <= 0 or _phase != Phase.INSPECT)
	UITheme.style_button(_btn_probe, _tool == Tool.PROBE, Color(0.88, 0.56, 0.30), 10, 14)
	_btn_zoom.text = "🔎 بستن ذره‌بین" if _zoom_active else "🔍 ذره‌بین ۳بعدی (کلیک‌راست)"
	UITheme.style_button(_btn_zoom, _zoom_active, UITheme.COL_GOLD_BRIGHT, 10, 14)

func _populate_hint_drawer() -> void:
	var lines: Array[String] = []
	for key in _round_data.get("clues", []):
		if GameData.tip_by_clue_key.has(key):
			var tip: Dictionary = GameData.tip_by_clue_key[key]
			lines.append("[color=#f7d87a]• %s[/color] (%s)" % [tip["title"], tip["category"]])
	if _round_data.get("ostad_tricks", []).size() > 0:
		lines.append("\n[color=#e07a6a]هشدار: استاد حداقل %s ترفند فریب فعال کرده![/color]" % GameData.to_persian_digits(_round_data["ostad_tricks"].size()))
	_hint_text.text = "\n".join(lines)

func _is_point_blocked_by_ui(pt: Vector2) -> bool:
	if _top_bar != null and _top_bar.get_global_rect().has_point(pt):
		return true
	if _bot_bar != null and _bot_bar.get_global_rect().has_point(pt):
		return true
	if _hint_panel != null and _hint_panel.visible and _hint_panel.get_global_rect().has_point(pt):
		return true
	if _result_panel != null and _result_panel.visible and _result_panel.get_global_rect().has_point(pt):
		return true
	return false

func _ray_to_sphere_hit(orig: Vector3, dir: Vector3, center: Vector3, radius: float) -> float:
	var oc := orig - center
	var b := oc.dot(dir)
	var c := oc.dot(oc) - radius * radius
	var disc := b * b - c
	if disc < 0.0:
		return -1.0
	var t := -b - sqrt(disc)
	return t if t > 0.0 else -1.0

func _pick_hand_3d(screen_pt: Vector2) -> Vector2i:
	var orig := _camera.project_ray_origin(screen_pt)
	var dir := _camera.project_ray_normal(screen_pt)
	var best_t := 9999.0
	var best := Vector2i(-1, -1)
	for i in range(_rigs.size()):
		for s in range(2):
			var c := _rigs[i].get_hand_world_center(s)
			var t := _ray_to_sphere_hit(orig, dir, c, 0.135)
			if t > 0.0 and t < best_t:
				best_t = t
				best = Vector2i(i, s)
	return best

func _pick_person_3d(screen_pt: Vector2) -> int:
	# Check head, torso, AND hands so clicking ANY part of a person selects them for خالی‌بازی!
	var orig := _camera.project_ray_origin(screen_pt)
	var dir := _camera.project_ray_normal(screen_pt)
	var best_t := 9999.0
	var best := -1
	for i in range(_rigs.size()):
		var rig: Char3DRig = _rigs[i]
		for target in [
			[rig.get_head_world_center(), 0.22],
			[rig.get_body_world_center(), 0.30],
			[rig.get_hand_world_center(0), 0.16],
			[rig.get_hand_world_center(1), 0.16],
		]:
			var t := _ray_to_sphere_hit(orig, dir, target[0], target[1])
			if t > 0.0 and t < best_t:
				best_t = t
				best = i
	return best

func _clear_hovers() -> void:
	for r in _rigs:
		r.hand_hovered_state[0] = false
		r.hand_hovered_state[1] = false
		r.body_hovered = false
	_hovered_char = -1
	_hovered_side = -1
	DisplayServer.cursor_set_shape(DisplayServer.CURSOR_ARROW)

func _update_hover(screen_pt: Vector2) -> void:
	if _phase != Phase.INSPECT or _is_point_blocked_by_ui(screen_pt):
		if _hovered_char >= 0:
			_clear_hovers()
		return

	if _tool == Tool.CALL_POOCH:
		var p_idx := _pick_person_3d(screen_pt)
		if p_idx != _hovered_char or _hovered_side != -1:
			_clear_hovers()
			_hovered_char = p_idx
			if p_idx >= 0:
				_rigs[p_idx].body_hovered = true
				DisplayServer.cursor_set_shape(DisplayServer.CURSOR_POINTING_HAND)
				_lbl_probe_feedback.text = "کلیک کن تا %s خالی‌بازی کنه!" % _rigs[p_idx].display_name
		return

	var hit := _pick_hand_3d(screen_pt)
	if hit.x != _hovered_char or hit.y != _hovered_side:
		_clear_hovers()
		_hovered_char = hit.x
		_hovered_side = hit.y
		if hit.x >= 0 and hit.y >= 0 and not _rigs[hit.x].hand_eliminated[hit.y]:
			_rigs[hit.x].hand_hovered_state[hit.y] = true
			DisplayServer.cursor_set_shape(DisplayServer.CURSOR_POINTING_HAND)
			SoundFX.play("ui_hover", -14.0)
			var action_fa := "حدس گل روی" if _tool == Tool.GUESS_GOL else "آزمون روانی روی"
			_lbl_probe_feedback.text = "کلیک کن: %s %s" % [action_fa, ClueEngine.get_hand_label_fa(_rigs, hit.x, hit.y)]

func _perform_person_khali_bazi(char_idx: int) -> void:
	var rig: Char3DRig = _rigs[char_idx]
	# Count unrevealed hands on this person
	var openable: Array[int] = []
	for s in range(2):
		if not rig.hand_eliminated[s]:
			openable.append(s)
	if openable.is_empty():
		_lbl_probe_feedback.text = "هر دو دست %s قبلاً خالی شده!" % rig.display_name
		return

	_pooch_left -= 1
	_pooch_used += 1
	_clear_hovers()
	_phase = Phase.ANIM_KHALI
	_refresh_tool_buttons()

	# AUTHENTIC GOL-YA-POOCH RULE:
	# 1. FIRST reveal an empty hand of the chosen person (or lose if their only closed hand holds the Gol!)
	# 2. THEN perform 3D khali-bazi with their remaining closed hand(s)!
	var empty_sides: Array[int] = []
	for s in openable:
		if not rig.hand_has_gol[s]:
			empty_sides.append(s)

	if empty_sides.is_empty():
		# Only closed hand(s) hold the REAL GOL! Reveal immediately and end round.
		_end_round(false, false, "اوه! روی %s خالی‌بازی زدی و گل لو رفت!" % rig.display_name)
		return

	var reveal_side: int = empty_sides[randi() % empty_sides.size()]
	SoundFX.play("pooch_empty", -4.0)
	rig.hand_eliminated[reveal_side] = true
	_animate_open_hand(rig, reveal_side)
	rig.show_speech("بیا، این دستم پوچه!", 2.4)
	_lbl_status.text = "۱/۲: %s اول دست پوچش رو نشون داد!" % rig.display_name
	_lbl_probe_feedback.text = "%s ← %s پوچ بود، حالا خالی‌بازی می‌کنه..." % [rig.display_name, ClueEngine.get_hand_label_fa(_rigs, char_idx, reveal_side)]
	_update_hud_labels()

	var tw := create_tween()
	tw.tween_interval(0.62)
	tw.tween_callback(func():
		_lbl_status.text = "۲/۲: حالا %s داره با دست باقیمونده خالی‌بازی می‌کنه!" % rig.display_name
	)
	_append_khali_bazi_anim(tw, char_idx, 1.05)
	tw.tween_callback(func():
		_phase = Phase.INSPECT
		if _pooch_left == 0:
			_tool = Tool.GUESS_GOL
		_lbl_status.text = "حالا ادامه‌شو بررسی کن — گل دست کیه؟"
		_lbl_probe_feedback.text = "%s خالی‌بازی کرد (%s پوچ بود)." % [rig.display_name, ClueEngine.get_hand_label_fa(_rigs, char_idx, reveal_side)]
		_refresh_tool_buttons()
	)

func _on_hand_clicked(char_idx: int, side: int) -> void:
	if _phase != Phase.INSPECT:
		return
	var rig: Char3DRig = _rigs[char_idx]
	if rig.hand_eliminated[side]:
		return

	var is_real_gol: bool = (char_idx == _round_data["gol_char"] and side == _round_data["gol_side"])

	if _tool == Tool.PROBE:
		if _probes_left <= 0:
			return
		_probes_left -= 1
		SoundFX.play("probe_ping", -4.0)
		var msg := ClueEngine.apply_probe_reaction(_rigs, char_idx, side, is_real_gol, GameData.difficulty)
		_lbl_probe_feedback.text = "آزمون روی %s ← %s" % [ClueEngine.get_hand_label_fa(_rigs, char_idx, side), msg]
		if _probes_left == 0:
			_tool = Tool.GUESS_GOL
		_refresh_tool_buttons()
		return

	# Tool.GUESS_GOL
	if is_real_gol:
		_end_round(true, _pooch_used == 0, "")
	else:
		_end_round(false, false, "اشتباه! %s پوچ بود!" % ClueEngine.get_hand_label_fa(_rigs, char_idx, side))

func _animate_open_hand(rig: Char3DRig, side: int) -> void:
	var tw := create_tween()
	tw.tween_method(func(v: float): rig.hand_open[side] = v, 0.0, 1.0, 0.34)

func _end_round(won: bool, direct_hit: bool, custom_fail: String) -> void:
	_phase = Phase.REVEAL
	_hint_panel.visible = false
	_lbl_probe_feedback.text = ""
	_clear_hovers()
	_reset_zoom()

	var gc: int = _round_data["gol_char"]
	var gs: int = _round_data["gol_side"]
	var is_shahgol: bool = bool(_round_data.get("is_shahgol", false))
	var mult := 2 if is_shahgol else 1

	for i in range(3):
		for s in range(2):
			if _rigs[i].hand_open[s] < 0.9:
				_animate_open_hand(_rigs[i], s)
	_rigs[gc].hand_win_glow[gs] = 1.0
	_rigs[gc].debug_mark_hand[gs] = true
	_rigs[gc].debug_mark_face = true

	if won:
		SoundFX.play("gol_win", -3.0)
		var pts := (2 if direct_hit else 1) * mult
		_player_score += pts
		_result_title.text = ("🎯 تک‌ضرب معرکه! (+%s امتیاز)" if direct_hit else "★ گل رو گرفتی! (+%s امتیاز)") % GameData.to_persian_digits(pts)
		_result_title.add_theme_color_override("font_color", UITheme.COL_GOLD_BRIGHT)
		_lbl_status.text = "عالی! گل واقعی دست %s بود." % ClueEngine.get_hand_label_fa(_rigs, gc, gs)
		_rigs[1].show_speech("باریکلا! چشمات خیلی تیزه!", 2.6)
	else:
		SoundFX.play("gol_wrong", -3.0)
		_ostad_score += mult
		_result_title.text = "✕ %s (+%s امتیاز استاد)" % [custom_fail, GameData.to_persian_digits(mult)]
		_result_title.add_theme_color_override("font_color", Color(0.95, 0.48, 0.44))
		_lbl_status.text = "گل واقعی اینجا بود: %s" % ClueEngine.get_hand_label_fa(_rigs, gc, gs)
		_rigs[1].show_speech("این دست رو استادانه پنهان کردم!", 2.6)

	GameData.record_round_result(won, direct_hit, _player_score, _round_data.get("clues", []))
	_update_hud_labels()
	_refresh_tool_buttons()

	var lines: Array[String] = []
	lines.append("[b][color=#f7d87a]محل واقعی گل:[/color][/b] %s" % ClueEngine.get_hand_label_fa(_rigs, gc, gs))
	lines.append("\n[b][color=#66d4cf]نشانه‌های واقعی گل‌گیری در این دست:[/color][/b]")
	for h in _round_data.get("hints_fa", []):
		lines.append(h)

	var tricks: Array = _round_data.get("ostad_tricks", [])
	if tricks.size() > 0:
		lines.append("\n[b][color=#f08a7a]ترفندهای فریبِ استاد در این دست:[/color][/b]")
		for tk in tricks:
			if GameData.tip_by_trick_key.has(tk):
				var ot: Dictionary = GameData.tip_by_trick_key[tk]
				lines.append("• [b]%s[/b]: %s" % [ot["title"], ot["how_to_spot"]])
	else:
		lines.append("\n[color=#d8c6aa]در این دست ترفند فریب سنگینی فعال نبود.[/color]")

	_result_body.text = "\n".join(lines)
	_result_panel.visible = true

func _update_hud_labels() -> void:
	_lbl_round.text = "دست %s" % GameData.to_persian_digits(_round_num)
	_lbl_score.text = "شما: %s  |  استاد: %s" % [GameData.to_persian_digits(_player_score), GameData.to_persian_digits(_ostad_score)]
	_lbl_streak.text = "برد پیاپی: %s" % GameData.to_persian_digits(GameData.current_streak)
	_lbl_pooch.text = "خالی‌بازی: %s" % GameData.to_persian_digits(_pooch_left)

func _zoom_to_char(char_idx: int, close: bool) -> void:
	_zoom_active = close
	if not close:
		_zoom_target_pos = _cam_home_pos
		_zoom_target_look = _cam_home_look
		return
	var rig: Char3DRig = _rigs[char_idx]
	var focus := rig.position + Vector3(0.0, 0.58, 0.10)
	_zoom_target_look = focus
	_zoom_target_pos = focus + Vector3(0.0, 0.08, 1.24)

func _reset_zoom() -> void:
	_zoom_active = false
	_zoom_target_pos = _cam_home_pos
	_zoom_target_look = _cam_home_look

func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventMouseMotion:
		_update_hover(event.position)
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if _phase == Phase.INSPECT and not _is_point_blocked_by_ui(event.position):
			if _tool == Tool.CALL_POOCH:
				var p_idx := _pick_person_3d(event.position)
				if p_idx >= 0:
					_perform_person_khali_bazi(p_idx)
					get_viewport().set_input_as_handled()
			else:
				var hit := _pick_hand_3d(event.position)
				if hit.x >= 0:
					_on_hand_clicked(hit.x, hit.y)
					get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT:
		if _phase == Phase.INSPECT and not _is_point_blocked_by_ui(event.position):
			SoundFX.play("ui_click", -8.0)
			if _zoom_active:
				_reset_zoom()
			else:
				var p_idx := _pick_person_3d(event.position)
				_zoom_to_char(p_idx if p_idx >= 0 else 1, true)
			_refresh_tool_buttons()
			get_viewport().set_input_as_handled()
	elif event is InputEventKey and event.pressed:
		if event.keycode == KEY_Z and _phase == Phase.INSPECT:
			if _zoom_active:
				_reset_zoom()
			else:
				var p_idx := _pick_person_3d(get_viewport().get_mouse_position())
				_zoom_to_char(p_idx if p_idx >= 0 else 1, true)
			_refresh_tool_buttons()
		elif event.keycode == KEY_1 and _phase == Phase.INSPECT:
			_set_tool(Tool.GUESS_GOL)
		elif event.keycode == KEY_2 and _phase == Phase.INSPECT:
			_set_tool(Tool.CALL_POOCH)
		elif event.keycode == KEY_3 and _phase == Phase.INSPECT:
			_set_tool(Tool.PROBE)
		elif event.keycode == KEY_ENTER and _phase == Phase.REVEAL:
			_start_next_round()

func _process(delta: float) -> void:
	if not visible:
		return
	if _camera != null:
		_cam_cur_pos = _cam_cur_pos.lerp(_zoom_target_pos, clampf(delta * 5.8, 0.0, 1.0))
		_cam_cur_look = _cam_cur_look.lerp(_zoom_target_look, clampf(delta * 5.8, 0.0, 1.0))
		_camera.position = _cam_cur_pos
		_camera.look_at(_cam_cur_look, Vector3.UP)
	if _overlay_2d != null:
		_overlay_2d.queue_redraw()
