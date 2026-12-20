class_name CharacterRig
extends Node2D

## Painterly semi-realistic Persian character rig using high-art bust portraits
## (Farhad, Ustad Kamal with silver-white beard, Sasan) and matched painted hands
## (relaxed fist, locked-thumb tense fist, upturned open palm), layered with
## pixel-registered live micro-expressions, blinking, gaze darts, blush, sweat,
## swallow, neck pulse, tremors, wrist tilt, knuckle blanching, and Gol pearl!

signal hand_clicked(char_idx: int, side: int)
signal hand_hovered(char_idx: int, side: int, hovering: bool)

@export var char_idx: int = 1
@export var display_name: String = "استاد کمال"
@export var role_label: String = "استاد"
@export var is_master: bool = true

static var _soft_tex: ImageTexture = null
static var _tex_farhad: Texture2D = null
static var _tex_kamal: Texture2D = null
static var _tex_sasan: Texture2D = null
static var _tex_hand_open: Texture2D = null
static var _tex_hand_relax: Texture2D = null
static var _tex_hand_lock: Texture2D = null

# Portrait texture draw space (480x640 scaled around bottom-center pivot)
var _portrait_tex: Texture2D = null
var _portrait_scale: float = 0.62
var _portrait_offset: Vector2 = Vector2(-149.0, -322.0) # computed in _setup_preset

# Exact pixel-measured facial landmarks on each 480x640 portrait!
var _eye_l_px := Vector2(206, 189)
var _eye_r_px := Vector2(271, 189)
var _eye_w_px := 28.0
var _eye_h_px := 12.0
var _brow_l_px := Vector2(206, 170)
var _brow_r_px := Vector2(271, 170)
var _cheek_l_px := Vector2(192, 229)
var _cheek_r_px := Vector2(284, 229)
var _jaw_l_px := Vector2(182, 260)
var _jaw_r_px := Vector2(295, 260)
var _mouth_px := Vector2(240, 262)
var _throat_px := Vector2(242, 346)
var _sweat_px := Vector2(306, 152)
var _skin_lid_col := Color(0.76, 0.56, 0.42)
var _skin_lid_dark := Color(0.46, 0.30, 0.21)
var _iris_col := Color(0.24, 0.14, 0.07)
var _hand_tint := Color(1.0, 1.0, 1.0, 1.0)

# Hand base positions in rig-local space (resting right on the walnut table!)
const HAND_BASE_POS := [Vector2(-96, 128), Vector2(96, 128)]
const HAND_HIT_RADIUS := 62.0
const HAND_DRAW_SIZE := Vector2(106.0, 152.0) # keeps 292x420 aspect ratio!

# Dynamic idle animation
var _t: float = 0.0
var _blink_timer: float = 2.6
var _blink_amount: float = 0.0
var _blink_phase: float = 0.0
var _is_blinking: bool = false
var _lip_lick_t: float = 0.0
var _swallow_t: float = 0.0
var _pulse_phase: float = 0.0
var _look_smooth := Vector2.ZERO
var _wander_target := Vector2.ZERO
var _wander_timer := 2.2

# Persistent tell strengths (0..1)
var face_tells := {
	"gaze_target": Vector2.ZERO,
	"gaze_dart_to": Vector2.ZERO,
	"gaze_dart_active": false,
	"pupil_dilate": 0.0,
	"rapid_blink": 0.0,
	"blink_freeze": 0.0,
	"eye_squint": 0.0,
	"stare_overcontrol": 0.0,
	"jaw_clench": 0.0,
	"lip_press": 0.0,
	"lip_pale": 0.0,
	"lip_lick": 0.0,
	"eyebrow_flash": 0.0,
	"brow_furrow": 0.0,
	"cheek_flush": 0.0,
	"cheek_twitch": 0.0,
	"fake_smile": 0.0,
	"real_smile": 0.0,
	"nostril_flare": 0.0,
	"throat_swallow": 0.0,
	"breath_hold": 0.0,
	"fast_breath": 0.0,
	"neck_pulse": 0.0,
	"sweat_drop": 0.0,
	"torso_lean": 0.0,
	"head_tilt": 0.0,
	"head_defend": 0.0,
}

# Hand tells per side (0=screen-left, 1=screen-right)
var hand_tells: Array = [{}, {}]
var hand_open: Array[float] = [0.0, 0.0]
var hand_has_gol: Array[bool] = [false, false]
var hand_eliminated: Array[bool] = [false, false]
var hand_hovered_state: Array[bool] = [false, false]
var hand_offsets: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO]
var hand_scales: Array[float] = [1.0, 1.0]
var hand_probed_flash: Array[float] = [0.0, 0.0]
var hand_win_glow: Array[float] = [0.0, 0.0]
var is_shahgol_round: bool = false

# Temporary micro-expression boost (from probe/test!)
var _micro_timer: float = 0.0
var _micro_data: Dictionary = {}

# Speech reaction bubble
var speech_text: String = ""
var speech_alpha: float = 0.0
var speech_timer: float = 0.0

# Highlight cue rings (used after reveal)
var debug_mark_hand: Array[bool] = [false, false]
var debug_mark_face: bool = false

static func _ensure_assets() -> void:
	if _soft_tex == null:
		var sz := 96
		var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
		var half := (sz - 1) * 0.5
		for y in range(sz):
			for x in range(sz):
				var dx := (x - half) / half
				var dy := (y - half) / half
				var d := sqrt(dx * dx + dy * dy)
				var a := clampf(1.0 - d, 0.0, 1.0)
				a = a * a * (3.0 - 2.0 * a)
				img.set_pixel(x, y, Color(1.0, 1.0, 1.0, a))
		_soft_tex = ImageTexture.create_from_image(img)
	if _tex_farhad == null:
		_tex_farhad = load("res://assets/textures/farhad.png")
		_tex_kamal = load("res://assets/textures/kamal.png")
		_tex_sasan = load("res://assets/textures/sasan.png")
		_tex_hand_open = load("res://assets/textures/hand_open.png")
		_tex_hand_relax = load("res://assets/textures/hand_fist_relaxed.png")
		_tex_hand_lock = load("res://assets/textures/hand_fist_locked.png")

func _ready() -> void:
	_ensure_assets()
	_setup_preset()
	reset_tells()

func _setup_preset() -> void:
	if char_idx == 0:
		display_name = "فرهاد"
		role_label = "یار خونسرد"
		is_master = false
		_portrait_tex = _tex_farhad
		_portrait_scale = 0.62
		_eye_l_px = Vector2(209, 192)
		_eye_r_px = Vector2(270, 192)
		_eye_w_px = 28.0
		_eye_h_px = 12.0
		_brow_l_px = Vector2(208, 174)
		_brow_r_px = Vector2(271, 174)
		_cheek_l_px = Vector2(195, 232)
		_cheek_r_px = Vector2(282, 232)
		_jaw_l_px = Vector2(184, 260)
		_jaw_r_px = Vector2(294, 260)
		_mouth_px = Vector2(240, 264)
		_throat_px = Vector2(242, 344)
		_sweat_px = Vector2(304, 152)
		_skin_lid_col = Color(0.80, 0.62, 0.48)
		_skin_lid_dark = Color(0.42, 0.28, 0.20)
		_iris_col = Color(0.24, 0.34, 0.23)
		_hand_tint = Color(1.01, 0.99, 0.98)
	elif char_idx == 1:
		display_name = "استاد کمال"
		role_label = "استاد"
		is_master = true
		_portrait_tex = _tex_kamal
		_portrait_scale = 0.66
		_eye_l_px = Vector2(206, 189)
		_eye_r_px = Vector2(271, 189)
		_eye_w_px = 30.0
		_eye_h_px = 12.0
		_brow_l_px = Vector2(206, 170)
		_brow_r_px = Vector2(271, 170)
		_cheek_l_px = Vector2(192, 229)
		_cheek_r_px = Vector2(284, 229)
		_jaw_l_px = Vector2(182, 260)
		_jaw_r_px = Vector2(295, 260)
		_mouth_px = Vector2(240, 262)
		_throat_px = Vector2(242, 346)
		_sweat_px = Vector2(308, 150)
		_skin_lid_col = Color(0.75, 0.56, 0.43)
		_skin_lid_dark = Color(0.40, 0.25, 0.17)
		_iris_col = Color(0.25, 0.15, 0.08)
		_hand_tint = Color(0.95, 0.92, 0.90)
	else:
		display_name = "ساسان"
		role_label = "یار چابک"
		is_master = false
		_portrait_tex = _tex_sasan
		_portrait_scale = 0.62
		_eye_l_px = Vector2(205, 206)
		_eye_r_px = Vector2(276, 206)
		_eye_w_px = 32.0
		_eye_h_px = 13.0
		_brow_l_px = Vector2(204, 185)
		_brow_r_px = Vector2(277, 185)
		_cheek_l_px = Vector2(191, 246)
		_cheek_r_px = Vector2(289, 246)
		_jaw_l_px = Vector2(182, 276)
		_jaw_r_px = Vector2(298, 276)
		_mouth_px = Vector2(240, 286)
		_throat_px = Vector2(242, 358)
		_sweat_px = Vector2(306, 166)
		_skin_lid_col = Color(0.84, 0.65, 0.51)
		_skin_lid_dark = Color(0.45, 0.30, 0.21)
		_iris_col = Color(0.26, 0.16, 0.09)
		_hand_tint = Color(1.03, 1.01, 0.99)

	_portrait_offset = Vector2(-240.0 * _portrait_scale, -485.0 * _portrait_scale)

func _px_to_local(px: Vector2) -> Vector2:
	return _portrait_offset + px * _portrait_scale

func reset_tells() -> void:
	for k in face_tells.keys():
		if typeof(face_tells[k]) == TYPE_VECTOR2:
			face_tells[k] = Vector2.ZERO
		elif typeof(face_tells[k]) == TYPE_BOOL:
			face_tells[k] = false
		else:
			face_tells[k] = 0.0
	for s in range(2):
		hand_tells[s] = {
			"thumb_lock": 0.0,
			"knuckle_blanch": 0.0,
			"wrist_vein": 0.0,
			"weight_drop": 0.0,
			"hand_tremor": 0.0,
			"wrist_tilt": 0.0,
			"closer_body": 0.0,
			"fist_bulge": 0.0,
			"over_rigid": 0.0,
			"finger_squeeze": 0.0,
			"shoulder_tense": 0.0,
			"elbow_tuck": 0.0,
		}
		hand_open[s] = 0.0
		hand_has_gol[s] = false
		hand_eliminated[s] = false
		hand_hovered_state[s] = false
		hand_offsets[s] = Vector2.ZERO
		hand_scales[s] = 1.0
		hand_probed_flash[s] = 0.0
		hand_win_glow[s] = 0.0
		debug_mark_hand[s] = false
	debug_mark_face = false
	_micro_timer = 0.0
	_micro_data.clear()
	speech_timer = 0.0
	speech_alpha = 0.0
	_look_smooth = Vector2.ZERO

func trigger_micro_expression(data: Dictionary, duration: float = 0.95) -> void:
	_micro_data = data.duplicate()
	_micro_timer = duration
	if data.get("throat_swallow", 0.0) > 0.1:
		_swallow_t = 1.0
	if data.get("lip_lick", 0.0) > 0.1:
		_lip_lick_t = 1.0

func show_speech(text: String, duration: float = 2.6) -> void:
	speech_text = text
	speech_timer = duration
	speech_alpha = 1.0

func get_hand_local_pos(side: int) -> Vector2:
	return HAND_BASE_POS[side] + hand_offsets[side]

func get_hand_global_pos(side: int) -> Vector2:
	return to_global(get_hand_local_pos(side))

func hit_test_hand_screen(screen_pos: Vector2) -> int:
	# Transform screen/viewport coords cleanly through canvas + zoom inverse!
	var local_pt: Vector2 = get_global_transform_with_canvas().affine_inverse() * screen_pos
	for s in range(2):
		var c := get_hand_local_pos(s) + Vector2(0, 6.0)
		if local_pt.distance_to(c) <= HAND_HIT_RADIUS:
			return s
	return -1

func _eff(key: String) -> float:
	var base: float = float(face_tells.get(key, 0.0))
	if _micro_timer > 0.0 and _micro_data.has(key):
		var pulse := sin(clampf(_micro_timer / 0.95, 0.0, 1.0) * PI)
		return clampf(base + float(_micro_data[key]) * pulse, 0.0, 1.0)
	return base

func _process(delta: float) -> void:
	_t += delta
	_pulse_phase += delta * (4.4 + _eff("neck_pulse") * 5.0)

	_wander_timer -= delta
	if _wander_timer <= 0.0:
		_wander_timer = randf_range(1.8, 4.0)
		_wander_target = Vector2(randf_range(-0.14, 0.14), randf_range(-0.05, 0.08))
	var desired := _desired_eye_look()
	_look_smooth = _look_smooth.lerp(desired, clampf(delta * 8.0, 0.0, 1.0))

	if _micro_timer > 0.0:
		_micro_timer = maxf(0.0, _micro_timer - delta)
	if _lip_lick_t > 0.0:
		_lip_lick_t = maxf(0.0, _lip_lick_t - delta * 1.45)
	if _swallow_t > 0.0:
		_swallow_t = maxf(0.0, _swallow_t - delta * 1.25)

	if float(face_tells["lip_lick"]) > 0.3 and _lip_lick_t <= 0.0 and fmod(_t + char_idx * 1.3, 4.4) < delta:
		_lip_lick_t = 1.0
	if float(face_tells["throat_swallow"]) > 0.3 and _swallow_t <= 0.0 and fmod(_t + char_idx * 1.9, 4.0) < delta:
		_swallow_t = 1.0

	var rapid := _eff("rapid_blink")
	var freeze := _eff("blink_freeze")
	if freeze > 0.45:
		_blink_amount = move_toward(_blink_amount, 0.0, delta * 10.0)
	else:
		_blink_timer -= delta * (1.0 + rapid * 2.4)
		if _blink_timer <= 0.0 and not _is_blinking:
			_is_blinking = true
			_blink_phase = 0.0
		if _is_blinking:
			_blink_phase += delta * 11.5
			if _blink_phase >= PI:
				_is_blinking = false
				_blink_amount = 0.0
				_blink_timer = randf_range(2.3, 4.5) / (1.0 + rapid * 2.1)
			else:
				_blink_amount = pow(sin(_blink_phase), 0.72)

	if speech_timer > 0.0:
		speech_timer -= delta
		if speech_timer < 0.45:
			speech_alpha = maxf(0.0, speech_timer / 0.45)
	else:
		speech_alpha = move_toward(speech_alpha, 0.0, delta * 3.0)

	for s in range(2):
		hand_probed_flash[s] = maxf(0.0, hand_probed_flash[s] - delta * 1.8)
		hand_win_glow[s] = maxf(0.0, hand_win_glow[s] - delta * 0.5)

	queue_redraw()

func _desired_eye_look() -> Vector2:
	var base_look: Vector2 = face_tells.get("gaze_target", Vector2.ZERO)
	if bool(face_tells.get("gaze_dart_active", false)):
		var cyc := fmod(_t + char_idx * 1.05, 3.3)
		if cyc < 0.76:
			base_look = face_tells.get("gaze_dart_to", Vector2.ZERO)
	if _micro_timer > 0.0 and _micro_data.has("gaze_dart_to"):
		base_look = _micro_data["gaze_dart_to"]
	var stare := _eff("stare_overcontrol")
	var v := base_look + _wander_target * (1.0 - stare)
	return Vector2(clampf(v.x, -1.0, 1.0), clampf(v.y, -1.0, 1.0))

func _soft_dab(center: Vector2, rx: float, ry: float, col: Color) -> void:
	if _soft_tex == null or col.a <= 0.004:
		return
	draw_texture_rect(_soft_tex, Rect2(center.x - rx, center.y - ry, rx * 2.0, ry * 2.0), false, col)

func _draw() -> void:
	var breath_hold := _eff("breath_hold")
	var fast_breath := _eff("fast_breath")
	var breath_freq := 1.65 + fast_breath * 2.2
	var breath_amp := (1.0 - breath_hold * 0.85) * (2.6 + fast_breath * 2.2)
	var breath := sin(_t * breath_freq + char_idx * 1.7) * breath_amp
	var lean_x := _eff("torso_lean") * 8.0
	var tilt := _eff("head_tilt") * 0.032 + _eff("head_defend") * (0.025 if char_idx == 2 else -0.025)

	# Grounding ambient shadow behind bust
	_soft_dab(Vector2(0, 10), 148, 128, Color(0.02, 0.01, 0.006, 0.36))

	# 1. Painted Portrait Bust with live subtle breathing & lean!
	var draw_pos := Vector2(lean_x, breath * 0.65 + _eff("head_defend") * 2.5)
	draw_set_transform(draw_pos, tilt, Vector2.ONE)

	if _portrait_tex != null:
		var dst := Rect2(_portrait_offset, Vector2(480.0, 640.0) * _portrait_scale)
		draw_texture_rect(_portrait_tex, dst, false, Color(1.0, 0.98, 0.95, 1.0))

	# 2. Pixel-aligned live facial micro-expressions!
	_draw_live_face_tells()

	# Face reveal golden ring
	if debug_mark_face:
		var fc := _px_to_local(Vector2(240, 210))
		var pulse_r := 76.0 + sin(_t * 6.0) * 3.5
		draw_arc(fc, pulse_r, 0, TAU, 48, Color(1.0, 0.84, 0.28, 0.86), 3.0, true)

	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# 3. Tasteful nameplate plaque cleanly above table back edge
	_draw_nameplate(Vector2(0, 28))

	# 4. Both painted hands resting naturally on the polished walnut table!
	for s in range(2):
		_draw_hand_sprite(s)

	# 5. Speech reaction bubble above head
	if speech_alpha > 0.02 and speech_text != "":
		var head_top := draw_pos + _px_to_local(Vector2(240, 44))
		_draw_speech_bubble(head_top)

func _draw_live_face_tells() -> void:
	var eye_l := _px_to_local(_eye_l_px)
	var eye_r := _px_to_local(_eye_r_px)
	var ew := _eye_w_px * _portrait_scale * 0.56
	var eh := _eye_h_px * _portrait_scale * 0.62

	# Subtle gaze dart / pupil dilation / shadow shift inside each eye!
	var gaze_shift := _look_smooth * Vector2(3.6, 1.4) * _portrait_scale
	var dilate := _eff("pupil_dilate")
	var squint := _eff("eye_squint")
	var fake_smile := _eff("fake_smile")

	for ep in [eye_l, eye_r]:
		if _blink_amount < 0.72:
			# Subtle moving iris/pupil shift ONLY when gazing away noticeably or dilating
			if gaze_shift.length() > 0.85 or dilate > 0.15:
				var p_off := gaze_shift
				var pr := (2.2 + dilate * 2.2) * _portrait_scale
				_soft_dab(ep + p_off, pr * 1.45, pr * 1.45, Color(0.05, 0.03, 0.02, 0.35 + dilate * 0.48))
				if gaze_shift.length() > 1.2:
					draw_circle(ep + p_off, pr * 0.85, Color(0.04, 0.03, 0.02, 0.68))
					draw_circle(ep + p_off + Vector2(-0.8, -0.8), 0.75, Color(1, 0.96, 0.88, 0.65))
		# Soft lower eyelid squint / upper eyelid blink drape (exact portrait skin match!)
		if _blink_amount > 0.06:
			var lid_h := eh * 2.25 * _blink_amount
			_soft_dab(ep + Vector2(0, -eh + lid_h * 0.45), ew * 1.25, maxf(1.5, lid_h * 0.72), _skin_lid_col * Color(1,1,1,minf(1.0, _blink_amount * 1.18)))
			if _blink_amount > 0.45:
				draw_line(ep + Vector2(-ew * 0.85, lid_h * 0.28), ep + Vector2(ew * 0.85, lid_h * 0.28), _skin_lid_dark * Color(1,1,1,0.80 * _blink_amount), 1.8, true)
		if squint > 0.12:
			_soft_dab(ep + Vector2(0, eh * 0.88), ew * 1.15, eh * 0.65 * squint, _skin_lid_col * Color(1,1,1,0.55 * squint))

	# Eyebrow flash (raise subtle shadow) & Brow furrow (tension between brows!)
	var flash := _eff("eyebrow_flash")
	if flash > 0.10:
		for bp_px in [_brow_l_px, _brow_r_px]:
			var bp := _px_to_local(bp_px)
			_soft_dab(bp + Vector2(0, -5.0 * flash), 12.0, 3.6, Color(0.10, 0.06, 0.04, 0.36 * flash))
			_soft_dab(bp + Vector2(0, -2.0), 11.0, 2.8, Color(0.95, 0.82, 0.66, 0.22 * flash))

	var furrow := _eff("brow_furrow")
	if furrow > 0.12:
		var glabella := _px_to_local((_brow_l_px + _brow_r_px) * 0.5 + Vector2(0, 4))
		_soft_dab(glabella, 11.0, 6.5, Color(0.26, 0.13, 0.08, 0.38 * furrow))
		draw_line(glabella + Vector2(-3.0, -3.5), glabella + Vector2(-2.2, 3.5), Color(0.22, 0.10, 0.06, 0.42 * furrow), 1.2, true)
		draw_line(glabella + Vector2(3.0, -3.5), glabella + Vector2(2.2, 3.5), Color(0.22, 0.10, 0.06, 0.42 * furrow), 1.2, true)

	# Cheek flush (warm blood-flow blush) & twitch
	var flush := _eff("cheek_flush")
	var twitch := _eff("cheek_twitch")
	if flush > 0.08:
		_soft_dab(_px_to_local(_cheek_l_px), 18.0, 13.0, Color(0.88, 0.26, 0.24, 0.34 * flush))
		_soft_dab(_px_to_local(_cheek_r_px), 18.0, 13.0, Color(0.88, 0.26, 0.24, 0.34 * flush))
	if twitch > 0.20 and fmod(_t, 2.2) < 0.35:
		var tx := sin(_t * 36.0) * 2.0 * twitch
		_soft_dab(_px_to_local(_cheek_l_px) + Vector2(tx, -4.0), 8.0, 4.0, Color(0.24, 0.12, 0.08, 0.32 * twitch))

	# Jaw clench (masseter highlight + tension crease)
	var jaw := _eff("jaw_clench")
	if jaw > 0.10:
		var pj := sin(_t * 14.0) * 0.28 + 0.72
		for jpx in [_jaw_l_px, _jaw_r_px]:
			var jp := _px_to_local(jpx)
			_soft_dab(jp, 9.0, 12.0, Color(0.95, 0.80, 0.64, 0.26 * jaw * pj))
			_soft_dab(jp + Vector2(0, 6.0), 8.0, 7.0, Color(0.24, 0.11, 0.07, 0.30 * jaw))

	# Mouth / Lip tells (lip press, lip pale ring, fake smile, lip lick)
	var mp := _px_to_local(_mouth_px)
	var lip_pale := _eff("lip_pale")
	var lip_press := _eff("lip_press")
	if lip_pale > 0.08:
		_soft_dab(mp, 20.0, 10.0, Color(0.95, 0.88, 0.80, 0.42 * lip_pale))
	if lip_press > 0.10:
		draw_line(mp + Vector2(-12, 0), mp + Vector2(12, 0), Color(0.24, 0.10, 0.08, 0.48 * lip_press), 2.2, true)
		_soft_dab(mp + Vector2(-14, 0), 4.0, 3.0, Color(0.22, 0.10, 0.07, 0.32 * lip_press))
		_soft_dab(mp + Vector2(14, 0), 4.0, 3.0, Color(0.22, 0.10, 0.07, 0.32 * lip_press))
	if fake_smile > 0.15:
		draw_line(mp + Vector2(-10, 0), mp + Vector2(-15, -3.5 * fake_smile), Color(0.28, 0.12, 0.09, 0.42 * fake_smile), 1.6, true)
		draw_line(mp + Vector2(10, 0), mp + Vector2(15, -3.5 * fake_smile), Color(0.28, 0.12, 0.09, 0.42 * fake_smile), 1.6, true)
	if _lip_lick_t > 0.05:
		var lx := sin(_lip_lick_t * PI * 1.3) * 6.5
		_soft_dab(mp + Vector2(lx, 1.5), 4.8, 2.8, Color(0.84, 0.42, 0.40, sin(_lip_lick_t * PI) * 0.80))

	# Throat swallow & carotid neck pulse!
	var tp := _px_to_local(_throat_px)
	if _swallow_t > 0.06:
		var sy := sin(_swallow_t * PI) * 8.0
		_soft_dab(tp + Vector2(0, sy), 9.0, 4.5, Color(0.95, 0.82, 0.68, 0.28 * sin(_swallow_t * PI)))
		_soft_dab(tp + Vector2(0, sy + 5.0), 10.0, 4.5, Color(0.22, 0.11, 0.07, 0.34 * sin(_swallow_t * PI)))
	var pulse_str := _eff("neck_pulse")
	if pulse_str > 0.10:
		var beat := pow(maxf(0.0, sin(_pulse_phase)), 4.0)
		var vp := tp + Vector2(13.0, -3.0)
		_soft_dab(vp, 5.5 + beat * 4.0, 8.0, Color(0.85, 0.24, 0.22, (0.20 + beat * 0.45) * pulse_str))

	# Temple sweat drop tell!
	var sweat := _eff("sweat_drop")
	if sweat > 0.10:
		var sp := _px_to_local(_sweat_px) + Vector2(0, fmod(_t * 14.0, 26.0) * sweat)
		_soft_dab(sp + Vector2(0, 1.0), 4.8, 6.4, Color(0.86, 0.96, 1.0, 0.56 * sweat))
		draw_circle(sp + Vector2(-0.8, -1.2), 1.3, Color(1.0, 1.0, 1.0, 0.92 * sweat))

func _draw_hand_sprite(side: int) -> void:
	var ht: Dictionary = hand_tells[side]
	var tremble := float(ht.get("hand_tremor", 0.0))
	var jitter := Vector2.ZERO
	if tremble > 0.05 and hand_open[side] < 0.35:
		jitter = Vector2(sin(_t * 42.0 + side * 2.1), cos(_t * 37.0 + char_idx)) * (2.6 * tremble)

	var closer_y := -float(ht.get("closer_body", 0.0)) * 14.0
	var weight_y := float(ht.get("weight_drop", 0.0)) * 11.0
	var hover_lift := -4.0 if (hand_hovered_state[side] and not hand_eliminated[side]) else 0.0
	var p := get_hand_local_pos(side) + Vector2(0, closer_y + weight_y + hover_lift) + jitter
	var bulge := 1.0 + float(ht.get("fist_bulge", 0.0)) * 0.08
	var sc := hand_scales[side] * bulge * (1.06 if (hand_hovered_state[side] and not hand_eliminated[side]) else 1.0)
	var tilt := float(ht.get("wrist_tilt", 0.0)) * (0.16 if side == 0 else -0.16)
	var op := hand_open[side]

	# Soft realistic ambient occlusion shadow grounding hand firmly on walnut wood!
	_soft_dab(p + Vector2(3, 18 - weight_y * 0.2), 54.0 * sc, 24.0 * sc, Color(0.02, 0.01, 0.005, 0.56))
	_soft_dab(p + Vector2(0, 16), 40.0 * sc, 15.0 * sc, Color(0.01, 0.005, 0.003, 0.44))

	# Interactive glowing hover / probe / reveal rings (centered directly on hand!)
	if hand_hovered_state[side] and not hand_eliminated[side]:
		_soft_dab(p + Vector2(0, -2), 68.0, 58.0, Color(1.0, 0.84, 0.34, 0.22))
		draw_arc(p + Vector2(0, -2), 56.0 + sin(_t * 6.0) * 2.0, 0, TAU, 40, Color(1.0, 0.86, 0.42, 0.90), 3.2, true)
	if hand_probed_flash[side] > 0.01:
		draw_arc(p + Vector2(0, -2), 58.0 + (1.0 - hand_probed_flash[side]) * 18.0, 0, TAU, 40, Color(0.26, 0.86, 0.84, hand_probed_flash[side]), 4.0, true)
	if debug_mark_hand[side]:
		var pr := 58.0 + sin(_t * 6.5) * 3.5
		draw_arc(p + Vector2(0, -2), pr, 0, TAU, 40, Color(1.0, 0.82, 0.24, 0.95), 3.4, true)
	if hand_win_glow[side] > 0.01:
		_soft_dab(p + Vector2(0, -2), 82.0, 72.0, Color(1.0, 0.82, 0.26, 0.36 * hand_win_glow[side]))

	# Side mirroring: our sprite has thumb on LEFT (= player's RIGHT hand viewed across table = screen-right side=1!)
	# So screen-left (side=0) flips horizontally so thumb is on INNER side for BOTH hands!
	var flip_x := -1.0 if side == 0 else 1.0
	var dim := 0.80 if (hand_eliminated[side] and not hand_has_gol[side]) else 1.0
	var tint := _hand_tint * Color(dim, dim, dim, 1.0)
	var dst := Rect2(-HAND_DRAW_SIZE.x * 0.5, -HAND_DRAW_SIZE.y * 0.56, HAND_DRAW_SIZE.x, HAND_DRAW_SIZE.y)

	draw_set_transform(p, tilt, Vector2(flip_x * sc, sc))
	if op > 0.35:
		draw_texture_rect(_tex_hand_open, dst, false, tint)
		if hand_has_gol[side]:
			var pulse := 1.0 + sin(_t * 6.5) * 0.07
			var gr := (15.5 if is_shahgol_round else 12.6) * pulse
			var gcol := Color(1.0, 0.74, 0.24, 0.52) if not is_shahgol_round else Color(1.0, 0.34, 0.28, 0.56)
			_soft_dab(Vector2(2, 6), gr * 2.8, gr * 2.8, gcol)
			_soft_dab(Vector2(4, 10), gr * 1.15, gr * 0.75, Color(0.08, 0.04, 0.01, 0.58))
			var core := Color(0.95, 0.72, 0.22) if not is_shahgol_round else Color(0.92, 0.22, 0.24)
			draw_circle(Vector2(2, 5), gr, core.darkened(0.32))
			draw_circle(Vector2(1, 4), gr * 0.88, core)
			_soft_dab(Vector2(-1.5, 1.0), gr * 0.42, gr * 0.34, Color(1.0, 0.98, 0.88, 0.94))
			draw_arc(Vector2(2, 5), gr, 0, TAU, 24, Color(1.0, 0.94, 0.65, 0.90), 1.8, true)
	else:
		# Smooth visual blend from RELAXED fist -> LOCKED-THUMB tense fist!
		var lock_v := clampf(float(ht.get("thumb_lock", 0.0)), 0.0, 1.0)
		var use_lock_tex := lock_v >= 0.45
		if use_lock_tex:
			draw_texture_rect(_tex_hand_lock, dst, false, tint)
		else:
			draw_texture_rect(_tex_hand_relax, dst, false, tint)

		# Extra knuckle blanching tell highlight overlay!
		var blanch := float(ht.get("knuckle_blanch", 0.0))
		if blanch > 0.12:
			_soft_dab(Vector2(-18, -2), 9.0, 6.5, Color(0.98, 0.94, 0.88, 0.48 * blanch))
			_soft_dab(Vector2(-5, -6), 9.5, 6.5, Color(0.98, 0.94, 0.88, 0.52 * blanch))
			_soft_dab(Vector2(9, -3), 9.0, 6.5, Color(0.98, 0.94, 0.88, 0.46 * blanch))

		# Extra raised wrist vein tell overlay!
		var vein := float(ht.get("wrist_vein", 0.0))
		if vein > 0.12:
			draw_line(Vector2(-6, -44), Vector2(-9, -14), Color(0.32, 0.38, 0.54, 0.55 * vein), 1.8, true)
			draw_line(Vector2(4, -44), Vector2(7, -14), Color(0.32, 0.38, 0.54, 0.52 * vein), 1.6, true)

	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	if hand_eliminated[side] and not hand_has_gol[side]:
		var tag_p := p + Vector2(0, 42)
		draw_rect(Rect2(tag_p.x - 24, tag_p.y - 11, 48, 22), Color(0.14, 0.10, 0.08, 0.92), true)
		draw_rect(Rect2(tag_p.x - 24, tag_p.y - 11, 48, 22), Color(0.68, 0.56, 0.42, 0.55), false, 1.2)
		draw_string(UITheme.font_bold(), Vector2(tag_p.x - 24, tag_p.y + 5), "پوچ", HORIZONTAL_ALIGNMENT_CENTER, 48, 13, Color(0.88, 0.78, 0.64, 0.95))

func _draw_nameplate(pos: Vector2) -> void:
	var w := 118.0 if is_master else 102.0
	var h := 26.0
	var rect := Rect2(pos.x - w * 0.5, pos.y - h * 0.5, w, h)
	var bg := Color(0.13, 0.068, 0.048, 0.92) if is_master else Color(0.09, 0.064, 0.052, 0.88)
	var brd := UITheme.COL_GOLD if is_master else UITheme.COL_GOLD_DIM
	draw_rect(rect, bg, true)
	draw_rect(rect, brd, false, 1.8 if is_master else 1.2)
	draw_string(UITheme.font_bold(), Vector2(pos.x - w * 0.5, pos.y + 5), display_name, HORIZONTAL_ALIGNMENT_CENTER, int(w), 14, UITheme.COL_GOLD_BRIGHT if is_master else UITheme.COL_TEXT)

func _draw_speech_bubble(pos: Vector2) -> void:
	var f := UITheme.font_bold()
	var txt_w := minf(270.0, f.get_string_size(speech_text, HORIZONTAL_ALIGNMENT_CENTER, -1, 13).x + 28.0)
	var w := maxf(120.0, txt_w)
	var h := 38.0
	var r := Rect2(pos.x - w * 0.5, pos.y - h * 0.5, w, h)
	draw_rect(r, Color(0.11, 0.07, 0.05, 0.95 * speech_alpha), true)
	draw_rect(r, UITheme.COL_GOLD * Color(1,1,1,speech_alpha), false, 2.0)
	var tri := PackedVector2Array([
		Vector2(pos.x - 8, r.end.y),
		Vector2(pos.x + 8, r.end.y),
		Vector2(pos.x, r.end.y + 10),
	])
	draw_colored_polygon(tri, Color(0.11, 0.07, 0.05, 0.95 * speech_alpha))
	draw_string(f, Vector2(r.position.x + 8, pos.y + 5), speech_text, HORIZONTAL_ALIGNMENT_CENTER, int(w - 16), 13, UITheme.COL_GOLD_BRIGHT * Color(1,1,1,speech_alpha))
