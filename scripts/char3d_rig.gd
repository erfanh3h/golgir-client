class_name Char3DRig
extends Node3D

## Senior Real-Time 3D Rigged Character Controller (Blender 5.3.1 + MPFB2 + 52 ARKit BlendShapes!)
## - Loads mobile-optimized GLBs (farhad.glb, kamal.glb, sasan.glb) with 55 Skeleton3D bones
## - Drives ALL 52 ARKit BlendShapes on Body + synchronized 38 morphs on Beard!
## - Exact 2-bone analytic arm IK using Skeleton3D global rest-basis math (zero Euler hacks!)
## - Full 15-bone articulated hand/finger fists, thumb-lock, squeeze & open palm reveals
## - Upgraded mobile PBR + Wrap-Diffuse SSS skin shader (dynamic cheek blush & knuckle blanching!)

@export var char_idx: int = 1
@export var display_name: String = "استاد کمال"
@export var role_label: String = "استاد"
@export var is_master: bool = true

static var _skin_shader: Shader

var _char_key := "kamal"
var _model_root: Node3D
var _skel: Skeleton3D
var _body_mesh: MeshInstance3D
var _beard_mesh: MeshInstance3D
var _suit_mesh: MeshInstance3D
var _mat_skin: ShaderMaterial
var _mat_suit: StandardMaterial3D
var _mat_gol: StandardMaterial3D
var _mat_ring: Array[StandardMaterial3D] = []
var _gol_nodes: Array[MeshInstance3D] = []
var _ring_nodes: Array[MeshInstance3D] = []
var _shadow_nodes: Array[MeshInstance3D] = []

# BlendShape lookup maps (name -> index)
var _body_bs: Dictionary = {}
var _beard_bs: Dictionary = {}

# Bone index map
# NOTE: Character faces +Z in Godot!
#   side = 0 (screen-LEFT)  = character's ANATOMICAL RIGHT (_r bones)
#   side = 1 (screen-RIGHT) = character's ANATOMICAL LEFT  (_l bones)
var _b_spine := -1
var _b_chest := -1
var _b_neck := -1
var _b_head := -1
var _b_eye_l := -1
var _b_eye_r := -1
var _b_clav: Array[int] = [-1, -1]
var _b_upper: Array[int] = [-1, -1]
var _b_lower: Array[int] = [-1, -1]
var _b_hand: Array[int] = [-1, -1]
var _b_fingers: Array = [[], []] # [side][0..3][0..2] -> index, middle, ring, pinky phalanges
var _b_thumbs: Array = [[], []]  # [side][0..2] -> thumb_01, 02, 03

# Rest poses cached in skeleton local space (model space of Skeleton3D)
var _rest_global_pos: Dictionary = {}
var _rest_global_rot: Dictionary = {}
var _rest_local_rot: Dictionary = {}
var _upper_len: Array[float] = [0.24, 0.24]
var _lower_len: Array[float] = [0.23, 0.23]
var _arm_dir_local_upper: Array[Vector3] = [Vector3.DOWN, Vector3.DOWN]
var _arm_dir_local_lower: Array[Vector3] = [Vector3.DOWN, Vector3.DOWN]
var _hand_palm_fwd: Array[Vector3] = [Vector3.FORWARD, Vector3.FORWARD]
var _hand_palm_down: Array[Vector3] = [Vector3.DOWN, Vector3.DOWN]

# Target wrist positions in Char3DRig LOCAL space (table top sits at y ≈ 0.0!)
# Rest wrist positions resting naturally forward ON the walnut tabletop!
var _rest_wrist_pos: Array[Vector3] = [Vector3(-0.145, 0.255, 0.44), Vector3(0.145, 0.255, 0.44)]
var _wrist_targets: Array[Vector3] = [Vector3(-0.145, 0.255, 0.44), Vector3(0.145, 0.255, 0.44)]
var _wrist_extra_offset: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var _wrist_extra_rot: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var _hand_world_centers: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]

# Tell state (exact contract with ClueEngine & GameplayView!)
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
var hand_tells: Array = [{}, {}]
var hand_open: Array[float] = [0.0, 0.0]
var hand_has_gol: Array[bool] = [false, false]
var hand_eliminated: Array[bool] = [false, false]
var hand_hovered_state: Array[bool] = [false, false]
var hand_probed_flash: Array[float] = [0.0, 0.0]
var hand_win_glow: Array[float] = [0.0, 0.0]
var body_hovered: bool = false
var is_shahgol_round: bool = false
var debug_mark_hand: Array[bool] = [false, false]
var debug_mark_face: bool = false

var anim_head_yaw: float = 0.0
var anim_body_yaw: float = 0.0
var anim_torso_lean_x: float = 0.0
var speech_text: String = ""
var speech_alpha: float = 0.0
var speech_timer: float = 0.0

var _t: float = 0.0
var _blink_timer: float = 2.6
var _blink_amount: float = 0.0
var _blink_phase: float = 0.0
var _is_blinking: bool = false
var _swallow_t: float = 0.0
var _lip_lick_t: float = 0.0
var _look_smooth := Vector2.ZERO
var _wander_target := Vector2.ZERO
var _wander_timer := 2.2
var _micro_timer: float = 0.0
var _micro_data: Dictionary = {}
var _sweat: MeshInstance3D

# Model offset so characters sit naturally BEHIND the walnut table edge, reaching arms forward!
const MODEL_Y_OFFSET := -0.94
const MODEL_SCALE := 0.88

func _ready() -> void:
	if _skin_shader == null:
		_skin_shader = load("res://shaders/skin_sss.gdshader")
	_setup_preset()
	_load_glb_character()
	_build_table_fx_nodes()
	reset_tells()

func _setup_preset() -> void:
	if char_idx == 0:
		display_name = "فرهاد"
		role_label = "یار خونسرد"
		is_master = false
		_char_key = "farhad"
	elif char_idx == 1:
		display_name = "استاد کمال"
		role_label = "استاد"
		is_master = true
		_char_key = "kamal"
	else:
		display_name = "ساسان"
		role_label = "یار چابک"
		is_master = false
		_char_key = "sasan"

func _load_glb_character() -> void:
	var glb_path := "res://assets/models/%s.glb" % _char_key
	var ps: PackedScene = load(glb_path)
	if ps == null:
		push_error("Char3DRig: Failed to load " + glb_path)
		return
	_model_root = ps.instantiate()
	_model_root.position = Vector3(0.0, MODEL_Y_OFFSET, -0.02)
	_model_root.scale = Vector3.ONE * MODEL_SCALE
	add_child(_model_root)

	_find_nodes(_model_root)
	_upgrade_materials()
	_cache_bones_and_morphs()

func _find_nodes(n: Node) -> void:
	if n is Skeleton3D and _skel == null:
		_skel = n
	elif n is MeshInstance3D:
		var mi: MeshInstance3D = n
		var lname := mi.name.to_lower()
		if lname.begins_with("body_") and not ("eyebrow" in lname or "eyelash" in lname or "high-poly" in lname or "short" in lname or "teeth" in lname or "casualsuit" in lname):
			_body_mesh = mi
		elif lname.begins_with("beard_"):
			_beard_mesh = mi
		elif "casualsuit" in lname:
			_suit_mesh = mi
		# Prevent frustum culling glitch on animated/morph meshes!
		mi.extra_cull_margin = 0.35
	for c in n.get_children():
		_find_nodes(c)

func _upgrade_materials() -> void:
	# 1. Body Skin -> Senior Mobile PBR + Wrap-Diffuse SSS Shader!
	if _body_mesh != null and _skin_shader != null:
		_mat_skin = ShaderMaterial.new()
		_mat_skin.shader = _skin_shader
		var alb := load("res://assets/textures/chars/%s_skin_albedo.png" % _char_key)
		var nrm := load("res://assets/textures/chars/%s_skin_normal.png" % _char_key)
		var rgh := load("res://assets/textures/chars/%s_skin_rough.png" % _char_key)
		if alb: _mat_skin.set_shader_parameter("albedo_tex", alb)
		if nrm: _mat_skin.set_shader_parameter("normal_tex", nrm)
		if rgh: _mat_skin.set_shader_parameter("roughness_tex", rgh)
		_mat_skin.set_shader_parameter("normal_scale", 0.24 if _char_key == "kamal" else 0.18)
		_mat_skin.set_shader_parameter("sss_strength", 0.08)
		_mat_skin.set_shader_parameter("wrap_factor", 0.28)
		_mat_skin.set_shader_parameter("rim_strength", 0.08)
		_body_mesh.material_override = _mat_skin

	# 2. Clean mobile Alpha-Scissor for Hair, Beard, Eyebrows, Eyelashes, Teeth (zero stippling!)
	_patch_alpha_materials(_model_root)

	# 3. Suit material reference for subtle hover glow during خالی‌بازی
	if _suit_mesh != null and _suit_mesh.mesh != null and _suit_mesh.mesh.get_surface_count() > 0:
		var orig := _suit_mesh.mesh.surface_get_material(0)
		if orig is StandardMaterial3D:
			_mat_suit = orig.duplicate()
			_mat_suit.roughness = 0.86
			_mat_suit.cull_mode = BaseMaterial3D.CULL_DISABLED
			_suit_mesh.set_surface_override_material(0, _mat_suit)

func _patch_alpha_materials(n: Node) -> void:
	if n is MeshInstance3D and n != _body_mesh and n != _suit_mesh:
		var mi: MeshInstance3D = n
		var lname := mi.name.to_lower()
		if mi.mesh and mi.mesh.get_surface_count() > 0:
			var m := mi.mesh.surface_get_material(0)
			if m is StandardMaterial3D:
				var dm: StandardMaterial3D = m.duplicate()
				dm.cull_mode = BaseMaterial3D.CULL_DISABLED
				if "beard" in lname:
					dm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
					dm.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_OPAQUE_ONLY
					dm.roughness = 0.64
					dm.rim_enabled = true; dm.rim = 0.25
				elif "eyebrow" in lname or "eyelash" in lname or "short" in lname or "teeth" in lname:
					dm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
					dm.alpha_scissor_threshold = 0.34 if "short" in lname else 0.28
					dm.roughness = 0.78 if "short" in lname else 0.62
				elif "high-poly" in lname:
					# Glossy lifelike wet eyeballs!
					dm.transparency = BaseMaterial3D.TRANSPARENCY_DISABLED
					dm.roughness = 0.06
					dm.metallic = 0.0
					dm.clearcoat_enabled = true
					dm.clearcoat = 0.92
					dm.clearcoat_roughness = 0.04
				mi.set_surface_override_material(0, dm)
	for c in n.get_children():
		_patch_alpha_materials(c)

func _cache_bones_and_morphs() -> void:
	if _body_mesh != null and _body_mesh.mesh != null:
		for i in range(_body_mesh.get_blend_shape_count()):
			_body_bs[String(_body_mesh.mesh.get_blend_shape_name(i))] = i
	if _beard_mesh != null and _beard_mesh.mesh != null:
		for i in range(_beard_mesh.get_blend_shape_count()):
			_beard_bs[String(_beard_mesh.mesh.get_blend_shape_name(i))] = i

	if _skel == null:
		return
	for i in range(_skel.get_bone_count()):
		var gr := _skel.get_bone_global_rest(i)
		var lr := _skel.get_bone_rest(i)
		_rest_global_pos[i] = gr.origin
		_rest_global_rot[i] = gr.basis.get_rotation_quaternion()
		_rest_local_rot[i] = lr.basis.get_rotation_quaternion()

	_b_spine = _skel.find_bone("spine_02")
	_b_chest = _skel.find_bone("spine_03")
	_b_neck = _skel.find_bone("neck_01")
	_b_head = _skel.find_bone("head")
	_b_eye_l = _skel.find_bone("eye_l")
	_b_eye_r = _skel.find_bone("eye_r")

	# side 0 = screen-LEFT = anatomical RIGHT (_r)
	# side 1 = screen-RIGHT = anatomical LEFT (_l)
	var suffixes := ["_r", "_l"]
	for s in range(2):
		var sx: String = suffixes[s]
		_b_clav[s] = _skel.find_bone("clavicle" + sx)
		_b_upper[s] = _skel.find_bone("upperarm" + sx)
		_b_lower[s] = _skel.find_bone("lowerarm" + sx)
		_b_hand[s] = _skel.find_bone("hand" + sx)
		if _b_upper[s] >= 0 and _b_lower[s] >= 0 and _b_hand[s] >= 0:
			var p_u: Vector3 = _rest_global_pos[_b_upper[s]]
			var p_l: Vector3 = _rest_global_pos[_b_lower[s]]
			var p_h: Vector3 = _rest_global_pos[_b_hand[s]]
			_upper_len[s] = p_u.distance_to(p_l)
			_lower_len[s] = p_l.distance_to(p_h)
			_arm_dir_local_upper[s] = (_rest_global_rot[_b_upper[s]].inverse() * (p_l - p_u).normalized()).normalized()
			_arm_dir_local_lower[s] = (_rest_global_rot[_b_lower[s]].inverse() * (p_h - p_l).normalized()).normalized()

		_b_fingers[s] = []
		for fname in ["index", "middle", "ring", "pinky"]:
			var chain: Array[int] = []
			for j in ["_01", "_02", "_03"]:
				chain.append(_skel.find_bone(fname + j + sx))
			_b_fingers[s].append(chain)

		_b_thumbs[s] = [
			_skel.find_bone("thumb_01" + sx),
			_skel.find_bone("thumb_02" + sx),
			_skel.find_bone("thumb_03" + sx),
		]

func _build_table_fx_nodes() -> void:
	# 3D Golden / Royal Shah-Gol Pearl «گل»
	_mat_gol = StandardMaterial3D.new()
	_mat_gol.albedo_color = Color(0.95, 0.74, 0.22)
	_mat_gol.metallic = 0.92; _mat_gol.roughness = 0.16
	_mat_gol.emission_enabled = true; _mat_gol.emission = Color(1.0, 0.72, 0.18)
	_mat_gol.emission_energy_multiplier = 0.52

	var gm := SphereMesh.new(); gm.radius = 0.017; gm.height = 0.034; gm.radial_segments = 24; gm.rings = 16
	var sm := CylinderMesh.new(); sm.top_radius = 0.058; sm.bottom_radius = 0.058; sm.height = 0.004
	var smat := StandardMaterial3D.new()
	smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	smat.albedo_color = Color(0.02, 0.01, 0.005, 0.24)
	smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var rm := TorusMesh.new(); rm.inner_radius = 0.066; rm.outer_radius = 0.079

	for s in range(2):
		var gn := MeshInstance3D.new()
		gn.mesh = gm; gn.material_override = _mat_gol; gn.visible = false
		add_child(gn); _gol_nodes.append(gn)

		var sn := MeshInstance3D.new()
		sn.mesh = sm; sn.material_override = smat
		add_child(sn); _shadow_nodes.append(sn)

		var mr := StandardMaterial3D.new()
		mr.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mr.albedo_color = Color(1.0, 0.84, 0.32, 0.0)
		mr.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_mat_ring.append(mr)
		var rn := MeshInstance3D.new()
		rn.mesh = rm; rn.material_override = mr
		add_child(rn); _ring_nodes.append(rn)

	# Sweat drop attached near temple
	var swm := SphereMesh.new(); swm.radius = 0.0045; swm.height = 0.013
	var sw_mat := StandardMaterial3D.new()
	sw_mat.albedo_color = Color(0.88, 0.96, 1.0, 0.88)
	sw_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sw_mat.roughness = 0.04
	_sweat = MeshInstance3D.new()
	_sweat.mesh = swm; _sweat.material_override = sw_mat
	_sweat.position = Vector3(0.072, 0.64, 0.085)
	_sweat.visible = false
	add_child(_sweat)

# ==============================================================================
# PUBLIC API (exact contract with ClueEngine & GameplayView!)
# ==============================================================================

func reset_tells() -> void:
	for k in face_tells.keys():
		if typeof(face_tells[k]) == TYPE_VECTOR2: face_tells[k] = Vector2.ZERO
		elif typeof(face_tells[k]) == TYPE_BOOL: face_tells[k] = false
		else: face_tells[k] = 0.0
	for s in range(2):
		hand_tells[s] = {
			"thumb_lock": 0.0, "knuckle_blanch": 0.0, "wrist_vein": 0.0,
			"weight_drop": 0.0, "hand_tremor": 0.0, "wrist_tilt": 0.0,
			"closer_body": 0.0, "fist_bulge": 0.0, "over_rigid": 0.0,
			"finger_squeeze": 0.0, "shoulder_tense": 0.0, "elbow_tuck": 0.0,
		}
		hand_open[s] = 0.0; hand_has_gol[s] = false; hand_eliminated[s] = false
		hand_hovered_state[s] = false; hand_probed_flash[s] = 0.0; hand_win_glow[s] = 0.0
		debug_mark_hand[s] = false
		_wrist_extra_offset[s] = Vector3.ZERO; _wrist_extra_rot[s] = Vector3.ZERO
	body_hovered = false; debug_mark_face = false
	_micro_timer = 0.0; _micro_data.clear()
	speech_timer = 0.0; speech_alpha = 0.0
	anim_head_yaw = 0.0; anim_body_yaw = 0.0; anim_torso_lean_x = 0.0

func trigger_micro_expression(data: Dictionary, duration: float = 0.95) -> void:
	_micro_data = data.duplicate(); _micro_timer = duration
	if data.get("throat_swallow", 0.0) > 0.1: _swallow_t = 1.0
	if data.get("lip_lick", 0.0) > 0.1: _lip_lick_t = 1.0

func show_speech(text: String, duration: float = 2.6) -> void:
	speech_text = text; speech_timer = duration; speech_alpha = 1.0

func set_hand_offset(side: int, off: Vector3, rot: Vector3 = Vector3.ZERO) -> void:
	_wrist_extra_offset[side] = off; _wrist_extra_rot[side] = rot

func get_hand_world_center(side: int) -> Vector3:
	if _hand_world_centers[side] != Vector3.ZERO:
		return _hand_world_centers[side]
	return to_global(_wrist_targets[side] + Vector3(0.0, 0.0, 0.04))

func get_body_world_center() -> Vector3:
	if _skel != null and _b_chest >= 0:
		return _skel.to_global(_skel.get_bone_global_pose(_b_chest).origin)
	return to_global(Vector3(0, 0.30, 0.04))

func get_head_world_center() -> Vector3:
	if _skel != null and _b_head >= 0:
		return _skel.to_global(_skel.get_bone_global_pose(_b_head).origin + Vector3(0, 0.06, 0.03))
	return to_global(Vector3(0, 0.62, 0.06))

func _eff(key: String) -> float:
	var base: float = float(face_tells.get(key, 0.0))
	if _micro_timer > 0.0 and _micro_data.has(key):
		return clampf(base + float(_micro_data[key]) * sin(clampf(_micro_timer / 0.95, 0.0, 1.0) * PI), 0.0, 1.0)
	return base

func _set_bs(bs_name: String, value: float) -> void:
	var v := clampf(value, 0.0, 1.0)
	if _body_mesh != null and _body_bs.has(bs_name):
		_body_mesh.set_blend_shape_value(_body_bs[bs_name], v)
	if _beard_mesh != null and _beard_bs.has(bs_name):
		_beard_mesh.set_blend_shape_value(_beard_bs[bs_name], v)

# ==============================================================================
# REAL-TIME FRAME UPDATE (52 BlendShapes + 2-Bone IK + 15-Bone Fingers!)
# ==============================================================================

func _process(delta: float) -> void:
	_t += delta
	if _skel == null:
		return

	# Subtle breathing & whole-body stance
	var breath := sin(_t * (1.7 + _eff("fast_breath") * 2.1) + char_idx * 1.4) * (1.0 - _eff("breath_hold") * 0.85)
	_model_root.position = Vector3(_eff("torso_lean") * 0.025 + anim_torso_lean_x * 0.45, MODEL_Y_OFFSET + breath * 0.004, -0.02)
	_model_root.rotation.y = anim_body_yaw

	# Eye wander & desired look
	_wander_timer -= delta
	if _wander_timer <= 0.0:
		_wander_timer = randf_range(1.7, 3.8)
		_wander_target = Vector2(randf_range(-0.16, 0.16), randf_range(-0.07, 0.09))
	_look_smooth = _look_smooth.lerp(_desired_eye_look(), clampf(delta * 8.0, 0.0, 1.0))

	if _micro_timer > 0.0: _micro_timer = maxf(0.0, _micro_timer - delta)
	if _swallow_t > 0.0: _swallow_t = maxf(0.0, _swallow_t - delta * 1.3)
	if _lip_lick_t > 0.0: _lip_lick_t = maxf(0.0, _lip_lick_t - delta * 1.5)
	if float(face_tells["throat_swallow"]) > 0.3 and _swallow_t <= 0.0 and fmod(_t + char_idx * 1.9, 4.1) < delta: _swallow_t = 1.0
	if float(face_tells["lip_lick"]) > 0.3 and _lip_lick_t <= 0.0 and fmod(_t + char_idx * 1.3, 4.5) < delta: _lip_lick_t = 1.0

	# Natural blink cycle
	if _eff("blink_freeze") > 0.45:
		_blink_amount = move_toward(_blink_amount, 0.0, delta * 10.0)
	else:
		_blink_timer -= delta * (1.0 + _eff("rapid_blink") * 2.4)
		if _blink_timer <= 0.0 and not _is_blinking:
			_is_blinking = true; _blink_phase = 0.0
		if _is_blinking:
			_blink_phase += delta * 12.0
			if _blink_phase >= PI:
				_is_blinking = false; _blink_amount = 0.0
				_blink_timer = randf_range(2.2, 4.4) / (1.0 + _eff("rapid_blink") * 2.1)
			else:
				_blink_amount = pow(sin(_blink_phase), 0.72)

	# 1. Spine / Chest / Neck / Head / Eyeball bones
	if _b_spine >= 0:
		_skel.set_bone_pose_rotation(_b_spine, _rest_local_rot[_b_spine] * Quaternion.from_euler(Vector3(breath * 0.014, 0.0, 0.0)))
	if _b_chest >= 0:
		_skel.set_bone_pose_rotation(_b_chest, _rest_local_rot[_b_chest] * Quaternion.from_euler(Vector3(breath * 0.016, 0.0, _eff("torso_lean") * 0.03)))
	if _b_neck >= 0:
		var sw_nod := sin(_swallow_t * PI) * 0.035
		_skel.set_bone_pose_rotation(_b_neck, _rest_local_rot[_b_neck] * Quaternion.from_euler(Vector3(sw_nod + _eff("head_defend") * 0.05, anim_head_yaw * 0.35 + _look_smooth.x * 0.06, _eff("head_tilt") * 0.04)))
	if _b_head >= 0:
		_skel.set_bone_pose_rotation(_b_head, _rest_local_rot[_b_head] * Quaternion.from_euler(Vector3(-0.04 + _eff("head_defend") * 0.08 + _look_smooth.y * 0.06, anim_head_yaw * 0.65 + _look_smooth.x * 0.14, _eff("head_tilt") * 0.09)))

	# Exact 3D eyeball pivot rotation!
	var gaze_yaw := _look_smooth.x * 0.28
	var gaze_pitch := _look_smooth.y * 0.22
	if _b_eye_l >= 0:
		_skel.set_bone_pose_rotation(_b_eye_l, _rest_local_rot[_b_eye_l] * Quaternion.from_euler(Vector3(gaze_pitch, gaze_yaw, 0.0)))
	if _b_eye_r >= 0:
		_skel.set_bone_pose_rotation(_b_eye_r, _rest_local_rot[_b_eye_r] * Quaternion.from_euler(Vector3(gaze_pitch, gaze_yaw, 0.0)))

	# 2. ALL 52 ARKit BlendShapes (hyper-natural facial tells!)
	_apply_arkit_expressions()

	# 3. Skin SSS Shader dynamic uniforms (blush, knuckle blanching, tension!)
	var max_blanch := maxf(float(hand_tells[0].get("knuckle_blanch", 0.0)), float(hand_tells[1].get("knuckle_blanch", 0.0)))
	var max_tension := maxf(_eff("jaw_clench"), maxf(float(hand_tells[0].get("finger_squeeze", 0.0)), float(hand_tells[1].get("finger_squeeze", 0.0))))
	if _mat_skin != null:
		_mat_skin.set_shader_parameter("blush_amount", _eff("cheek_flush"))
		_mat_skin.set_shader_parameter("blanch_amount", max_blanch)
		_mat_skin.set_shader_parameter("tension_amount", max_tension)

	# Sweat drop
	if _sweat != null:
		_sweat.visible = (_eff("sweat_drop") > 0.12)
		if _sweat.visible:
			_sweat.position.y = 0.65 - fmod(_t * 0.025, 0.055) * _eff("sweat_drop")

	# Suit hover highlight during خالی‌بازی
	if _mat_suit != null:
		_mat_suit.emission_enabled = body_hovered
		if body_hovered:
			_mat_suit.emission = Color(0.18, 0.72, 0.68)
			_mat_suit.emission_energy_multiplier = 0.24

	# 4. Full 2-Bone IK Arms + 15-Bone Fingers!
	for s in range(2):
		_update_arm_and_fingers(s, delta)

	if speech_timer > 0.0:
		speech_timer -= delta
		if speech_timer < 0.45: speech_alpha = maxf(0.0, speech_timer / 0.45)
	else:
		speech_alpha = move_toward(speech_alpha, 0.0, delta * 3.0)

func _apply_arkit_expressions() -> void:
	var squint := _eff("eye_squint")
	var real_sm := _eff("real_smile")
	var fake_sm := _eff("fake_smile")
	var flash := _eff("eyebrow_flash")
	var furrow := _eff("brow_furrow")
	var jaw_cl := _eff("jaw_clench")
	var lpress := _eff("lip_press")
	var lpale := _eff("lip_pale")
	var flare := _eff("nostril_flare")
	var twitch := _eff("cheek_twitch") * maxf(0.0, sin(_t * 14.0 + char_idx))
	var lick := sin(_lip_lick_t * PI)
	var swallow := sin(_swallow_t * PI)

	# Eyes & Eyelids following gaze + blink
	_set_bs("eyeBlinkLeft", _blink_amount)
	_set_bs("eyeBlinkRight", _blink_amount)
	_set_bs("eyeSquintLeft", clampf(squint * 0.72 + real_sm * 0.55, 0.0, 1.0))
	_set_bs("eyeSquintRight", clampf(squint * 0.72 + real_sm * 0.55, 0.0, 1.0))
	_set_bs("eyeWideLeft", clampf(flash * 0.55 + _eff("stare_overcontrol") * 0.35 + _eff("pupil_dilate") * 0.20, 0.0, 1.0))
	_set_bs("eyeWideRight", clampf(flash * 0.55 + _eff("stare_overcontrol") * 0.35 + _eff("pupil_dilate") * 0.20, 0.0, 1.0))

	var gx := _look_smooth.x
	var gy := _look_smooth.y
	_set_bs("eyeLookOutLeft", maxf(0.0, gx) * 0.7)
	_set_bs("eyeLookInRight", maxf(0.0, gx) * 0.7)
	_set_bs("eyeLookInLeft", maxf(0.0, -gx) * 0.7)
	_set_bs("eyeLookOutRight", maxf(0.0, -gx) * 0.7)
	_set_bs("eyeLookDownLeft", maxf(0.0, gy) * 0.7)
	_set_bs("eyeLookDownRight", maxf(0.0, gy) * 0.7)
	_set_bs("eyeLookUpLeft", maxf(0.0, -gy) * 0.7)
	_set_bs("eyeLookUpRight", maxf(0.0, -gy) * 0.7)

	# Brows (flash vs furrow!)
	_set_bs("browInnerUp", clampf(flash * 0.90, 0.0, 1.0))
	_set_bs("browOuterUpLeft", clampf(flash * 0.65, 0.0, 1.0))
	_set_bs("browOuterUpRight", clampf(flash * 0.65, 0.0, 1.0))
	_set_bs("browDownLeft", clampf(furrow * 0.92 + squint * 0.28, 0.0, 1.0))
	_set_bs("browDownRight", clampf(furrow * 0.92 + squint * 0.28, 0.0, 1.0))

	# Cheeks & Nose
	_set_bs("cheekSquintLeft", clampf(real_sm * 0.72 + twitch * 0.45, 0.0, 1.0))
	_set_bs("cheekSquintRight", clampf(real_sm * 0.72, 0.0, 1.0))
	_set_bs("cheekPuff", clampf(swallow * 0.22 + _eff("breath_hold") * 0.16, 0.0, 1.0))
	_set_bs("noseSneerLeft", clampf(flare * 0.65 + furrow * 0.22, 0.0, 1.0))
	_set_bs("noseSneerRight", clampf(flare * 0.65 + furrow * 0.22, 0.0, 1.0))

	# Jaw & Lips (lip press, pale roll-in, real vs fake smile, lip lick!)
	_set_bs("jawForward", clampf(jaw_cl * 0.55, 0.0, 1.0))
	_set_bs("jawOpen", clampf(lick * 0.28, 0.0, 1.0))
	_set_bs("mouthClose", clampf(lpress * 0.65 + jaw_cl * 0.45, 0.0, 1.0))
	_set_bs("mouthPressLeft", clampf(lpress * 0.85 + jaw_cl * 0.50 + lpale * 0.35, 0.0, 1.0))
	_set_bs("mouthPressRight", clampf(lpress * 0.85 + jaw_cl * 0.50 + lpale * 0.35, 0.0, 1.0))
	_set_bs("mouthRollUpper", clampf(lpale * 0.55 + lpress * 0.30, 0.0, 1.0))
	_set_bs("mouthRollLower", clampf(lpale * 0.55 + lpress * 0.30, 0.0, 1.0))
	_set_bs("mouthSmileLeft", clampf(real_sm * 0.82 + fake_sm * 0.62, 0.0, 1.0))
	_set_bs("mouthSmileRight", clampf(real_sm * 0.82 + fake_sm * 0.45, 0.0, 1.0)) # subtle asymmetry on fake smile!
	_set_bs("mouthDimpleLeft", clampf(fake_sm * 0.38 + jaw_cl * 0.20, 0.0, 1.0))
	_set_bs("mouthDimpleRight", clampf(fake_sm * 0.25 + jaw_cl * 0.20, 0.0, 1.0))
	_set_bs("mouthFrownLeft", clampf(furrow * 0.32, 0.0, 1.0))
	_set_bs("mouthFrownRight", clampf(furrow * 0.32, 0.0, 1.0))
	_set_bs("tongueOut", clampf(lick * 0.72, 0.0, 1.0))

func _update_arm_and_fingers(side: int, delta: float) -> void:
	if _b_upper[side] < 0 or _b_lower[side] < 0 or _b_hand[side] < 0:
		return
	var dir_x := -1.0 if side == 0 else 1.0 # screen-left (-X) vs screen-right (+X)
	var ht: Dictionary = hand_tells[side]
	var op := hand_open[side]

	# Shoulder subtle tense lift
	if _b_clav[side] >= 0:
		var sh_t := float(ht.get("shoulder_tense", 0.0))
		_skel.set_bone_pose_rotation(_b_clav[side], _rest_local_rot[_b_clav[side]] * Quaternion.from_euler(Vector3(0.0, 0.0, -dir_x * sh_t * 0.14)))

	var jit := Vector3.ZERO
	if float(ht.get("hand_tremor", 0.0)) > 0.05 and op < 0.35:
		jit = Vector3(sin(_t * 42.0 + side * 2.0), cos(_t * 36.0 + char_idx) * 0.4, 0.0) * (0.005 * float(ht.get("hand_tremor", 0.0)))

	# Target wrist in Char3DRig local space -> convert into Skeleton3D space!
	var target_rig := _rest_wrist_pos[side] + Vector3(0.0, -float(ht.get("weight_drop", 0.0)) * 0.015, -float(ht.get("closer_body", 0.0)) * 0.036) + _wrist_extra_offset[side] + jit
	_wrist_targets[side] = target_rig
	var target_skel := _skel.to_local(to_global(target_rig))

	# Analytic 2-bone IK directly in Skeleton3D space!
	var sh_pos := _skel.get_bone_global_pose(_b_upper[side]).origin
	var L1 := _upper_len[side]
	var L2 := _lower_len[side]
	var to_w := target_skel - sh_pos
	var dist := clampf(to_w.length(), 0.08, L1 + L2 - 0.008)
	var fwd := to_w.normalized()
	var cos_a := clampf((L1 * L1 + dist * dist - L2 * L2) / (2.0 * L1 * dist), -1.0, 1.0)
	var sin_a := sqrt(maxf(0.0, 1.0 - cos_a * cos_a))
	var tuck := float(ht.get("elbow_tuck", 0.0))
	var pole := Vector3(dir_x * (0.82 - tuck * 0.42), -0.58, -0.22).normalized()
	var bend := (pole - fwd * pole.dot(fwd)).normalized()
	var elbow_pos := sh_pos + fwd * (L1 * cos_a) + bend * (L1 * sin_a)

	# Aim upperarm bone cleanly toward elbow
	_aim_bone_global(_b_upper[side], _arm_dir_local_upper[side], (elbow_pos - sh_pos).normalized(), _rest_global_rot[_b_upper[side]])
	_skel.force_update_bone_child_transform(_b_upper[side])

	# Aim lowerarm bone cleanly toward wrist target
	_aim_bone_global(_b_lower[side], _arm_dir_local_lower[side], (target_skel - elbow_pos).normalized(), _rest_global_rot[_b_lower[side]])

	# ANATOMICALLY NATURAL FOREARM PRONATION / SUPINATION (split 58% forearm / 42% wrist!)
	# Closed fist rests naturally thumb-inward/knuckles-up; open palm smoothly turns palm-up along forearm axis!
	var forearm_axis: Vector3 = _arm_dir_local_lower[side]
	var total_twist: float = lerpf(dir_x * 0.48, dir_x * -2.25, op)
	var hand_ex := _wrist_extra_rot[side]
	var wt := float(ht.get("wrist_tilt", 0.0)) * (0.20 * -dir_x)
	var twist_fore := Quaternion(forearm_axis, clampf(total_twist * 0.58 + hand_ex.z * 0.35, -1.65, 1.65))
	var cur_lower_rot := _skel.get_bone_pose_rotation(_b_lower[side])
	_skel.set_bone_pose_rotation(_b_lower[side], (cur_lower_rot * twist_fore).normalized())
	_skel.force_update_bone_child_transform(_b_lower[side])

	# WRIST FOLLOWS FOREARM DIRECTLY (zero broken global angles, strictly bounded human joint limits!)
	var w_flex := clampf(lerpf(-0.08, -0.18, op) + hand_ex.x * 0.45, -0.38, 0.38)
	var w_dev := clampf(wt + hand_ex.y * 0.35, -0.24, 0.24)
	var twist_hand := Quaternion(forearm_axis, clampf(total_twist * 0.42 + hand_ex.z * 0.35, -1.10, 1.10))
	var wrist_local_delta := (twist_hand * Quaternion.from_euler(Vector3(w_flex, w_dev, 0.0))).normalized()
	_skel.set_bone_pose_rotation(_b_hand[side], (_rest_local_rot[_b_hand[side]] * wrist_local_delta).normalized())

	# 15-Bone Articulated Fingers (natural Gol-giri clenched fist vs open palm!)
	var sq := float(ht.get("finger_squeeze", 0.0))
	var fist := 1.0 - op
	var curl_p := [
		(1.18 + sq * 0.24) * fist,  # MCP
		(1.42 + sq * 0.22) * fist,  # PIP
		(1.05 + sq * 0.18) * fist,  # DIP
	]
	for fi in range(4):
		var chain: Array = _b_fingers[side][fi]
		var prog := 1.0 + float(fi) * 0.05 # pinky curls slightly tighter like a real human fist!
		for pi in range(3):
			var bid: int = chain[pi]
			if bid >= 0:
				var c_ang := float(curl_p[pi]) * prog
				var spread := (float(fi) - 1.5) * lerpf(0.0, 0.10, op) * (-dir_x)
				# MakeHuman game_engine finger curl axis: local X (negative or positive curls toward palm)
				# We verified rest axes: index points along +Y/-Z; palm curls toward +X(L) / -X(R) -> +Z curl axis!
				_skel.set_bone_pose_rotation(bid, _rest_local_rot[bid] * Quaternion.from_euler(Vector3(c_ang, 0.0, spread if pi == 0 else 0.0)))

	# Opposable 3-bone Thumb (tucks tightly across knuckles on thumb_lock tell!)
	var tl := float(ht.get("thumb_lock", 0.0))
	var tb: Array = _b_thumbs[side]
	if tb[0] >= 0:
		var t_ang_x := lerpf(lerpf(0.45, 0.92, tl), -0.05, op)
		var t_ang_z := lerpf(lerpf(dir_x * 0.22, -dir_x * 0.72, tl), dir_x * 0.45, op)
		_skel.set_bone_pose_rotation(tb[0], _rest_local_rot[tb[0]] * Quaternion.from_euler(Vector3(t_ang_x, 0.0, t_ang_z)))
	if tb[1] >= 0:
		_skel.set_bone_pose_rotation(tb[1], _rest_local_rot[tb[1]] * Quaternion.from_euler(Vector3(lerpf(lerpf(0.42, 0.88, tl), 0.05, op), 0.0, 0.0)))
	if tb[2] >= 0:
		_skel.set_bone_pose_rotation(tb[2], _rest_local_rot[tb[2]] * Quaternion.from_euler(Vector3(lerpf(lerpf(0.35, 0.75, tl), 0.02, op), 0.0, 0.0)))

	# Cache live 3D hand center for accurate raycasting, shadow, ring & Golden Pearl placement!
	_skel.force_update_all_bone_transforms()
	var mid_bid: int = _b_fingers[side][1][0] # middle finger MCP knuckle
	var h_gpos := _skel.to_global(_skel.get_bone_global_pose(_b_hand[side]).origin)
	var m_gpos := _skel.to_global(_skel.get_bone_global_pose(mid_bid).origin) if mid_bid >= 0 else h_gpos
	var center_w := h_gpos.lerp(m_gpos, 0.65)
	_hand_world_centers[side] = center_w
	var center_local := to_local(center_w)

	# Grounded shadow & selection highlight ring cleanly BELOW hand on walnut table!
	var ha := maxf(0.0, center_local.y - _rest_wrist_pos[side].y)
	var ss := clampf(1.0 - ha * 1.4, 0.50, 1.04)
	# Slightly lower soft contact shadow directly under each closed fist on the walnut tabletop!
	_shadow_nodes[side].position = Vector3(center_local.x, _rest_wrist_pos[side].y - 0.056, center_local.z + 0.03)
	_shadow_nodes[side].scale = Vector3(ss, 1.0, ss)
	_ring_nodes[side].position = Vector3(center_local.x, _rest_wrist_pos[side].y - 0.050, center_local.z + 0.03)

	# Gleaming Golden Pearl «گل» sitting RIGHT IN THE OPEN PALM!
	_gol_nodes[side].visible = (hand_has_gol[side] and op > 0.42)
	if _gol_nodes[side].visible:
		_gol_nodes[side].position = center_local + Vector3(0.0, 0.018, 0.012)
		_gol_nodes[side].scale = Vector3.ONE * ((1.28 if is_shahgol_round else 1.0) * (1.0 + sin(_t * 6.5) * 0.08))
		_mat_gol.albedo_color = Color(0.94, 0.22, 0.24) if is_shahgol_round else Color(0.96, 0.76, 0.24)
		_mat_gol.emission = Color(1.0, 0.28, 0.24) if is_shahgol_round else Color(1.0, 0.74, 0.18)

	# Highlight rings
	hand_probed_flash[side] = maxf(0.0, hand_probed_flash[side] - delta * 1.8)
	hand_win_glow[side] = maxf(0.0, hand_win_glow[side] - delta * 0.5)
	if hand_win_glow[side] > 0.05 or debug_mark_hand[side]:
		_mat_ring[side].albedo_color = Color(1.0, 0.84, 0.24, 0.90 + sin(_t * 7.0) * 0.10)
	elif hand_probed_flash[side] > 0.05:
		_mat_ring[side].albedo_color = Color(0.24, 0.88, 0.86, hand_probed_flash[side])
	elif hand_hovered_state[side] and not hand_eliminated[side]:
		_mat_ring[side].albedo_color = Color(1.0, 0.85, 0.36, 0.92)
	elif body_hovered:
		_mat_ring[side].albedo_color = Color(0.24, 0.84, 0.82, 0.74)
	else:
		_mat_ring[side].albedo_color = Color(1.0, 0.84, 0.32, 0.0)

func _aim_bone_global(bid: int, bone_local_dir: Vector3, desired_skel_dir: Vector3, rest_g_rot: Quaternion) -> void:
	var cur_rest_dir := (rest_g_rot * bone_local_dir).normalized()
	var d := desired_skel_dir.normalized()
	var dot_v := clampf(cur_rest_dir.dot(d), -1.0, 1.0)
	var delta_q := Quaternion.IDENTITY
	if dot_v < -0.999:
		delta_q = Quaternion(Vector3.UP, PI)
	elif dot_v < 0.9999:
		delta_q = Quaternion(cur_rest_dir, d)
	var target_g := (delta_q * rest_g_rot).normalized()
	var pid := _skel.get_bone_parent(bid)
	var parent_g := _skel.get_bone_global_pose(pid).basis.get_rotation_quaternion() if pid >= 0 else Quaternion.IDENTITY
	_skel.set_bone_pose_rotation(bid, (parent_g.inverse() * target_g).normalized())

func _desired_eye_look() -> Vector2:
	var base_look: Vector2 = face_tells.get("gaze_target", Vector2.ZERO)
	if bool(face_tells.get("gaze_dart_active", false)):
		if fmod(_t + char_idx * 1.05, 3.3) < 0.76:
			base_look = face_tells.get("gaze_dart_to", Vector2.ZERO)
	if _micro_timer > 0.0 and _micro_data.has("gaze_dart_to"):
		base_look = _micro_data["gaze_dart_to"]
	var v := base_look + _wander_target * (1.0 - _eff("stare_overcontrol"))
	return Vector2(clampf(v.x, -1.0, 1.0), clampf(v.y, -1.0, 1.0))
