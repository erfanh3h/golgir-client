class_name Char3DRig
extends Node3D

## 100% PURE 3D SCULPTED & RIGGED PERSIAN CHARACTER (ZERO 2D PHOTOS!)
## - Continuous watertight sculpted 3D head (6,336 verts) with recessed eye sockets,
##   sculpted Persian nose, nostrils, philtrum, Cupid's bow lips, cheekbones, jaw & chin
## - Custom Wrap-Diffuse Subsurface Scattering Skin Shader (skin_sss.gdshader)
##   with procedural pore normal map & live blush/blanch/roughness uniforms!
## - Continuous sculpted 3D hair, silver-white beard (Ustad Kamal), mustache & tailored vest
## - Full 2-bone analytic IK 3D arms (shoulder -> upper arm -> elbow -> forearm -> cuff -> wrist)
## - Anatomical sculpted 3D palm + 4 three-jointed fingers + 2-joint thumb + fingernails!

@export var char_idx: int = 1
@export var display_name: String = "استاد کمال"
@export var role_label: String = "استاد"
@export var is_master: bool = true

static var _cache_ok := false
static var _skin_shader: Shader
static var _nrm_skin: Texture2D
static var _nrm_hair: Texture2D
static var _nrm_cloth: Texture2D
static var _mesh_vest: Mesh
static var _mesh_palm: Mesh
static var _head_meshes: Dictionary = {}
static var _hair_meshes: Dictionary = {}
static var _beard_meshes: Dictionary = {}
static var _mustache_meshes: Dictionary = {}

var _char_key := "kamal"
var _skin_col := Color(0.76, 0.56, 0.42)
var _hair_col := Color(0.11, 0.09, 0.085)
var _beard_col := Color(0.76, 0.76, 0.80)
var _iris_col := Color(0.28, 0.16, 0.08)
var _vest_col := Color(0.38, 0.09, 0.10)
var _accent_col := Color(0.84, 0.64, 0.26)
var _shirt_col := Color(0.82, 0.77, 0.69)
var _has_beard := true
var _has_silver := false

# Live ShaderMaterials (SSS skin, blush, knuckle blanching!)
var _mat_head: ShaderMaterial
var _mat_body_skin: ShaderMaterial
var _mat_knuckle: Array[ShaderMaterial] = []
var _mat_lip: StandardMaterial3D
var _mat_hair: StandardMaterial3D
var _mat_beard: StandardMaterial3D
var _mat_vest: StandardMaterial3D
var _mat_shirt: StandardMaterial3D
var _mat_accent: StandardMaterial3D
var _mat_nail: StandardMaterial3D
var _mat_eye: StandardMaterial3D
var _mat_vein: StandardMaterial3D
var _mat_neck_vein: StandardMaterial3D
var _mat_ring: Array[StandardMaterial3D] = []
var _mat_gol: StandardMaterial3D

# Skeletal hierarchy nodes
var _body_root: Node3D
var _torso_pivot: Node3D
var _neck_pivot: Node3D
var _adams_apple: MeshInstance3D
var _neck_pulse_node: MeshInstance3D
var _head_pivot: Node3D
var _eye_l: Node3D
var _eye_r: Node3D
var _pupil_l: MeshInstance3D
var _pupil_r: MeshInstance3D
var _lid_top_l: Node3D
var _lid_top_r: Node3D
var _lid_bot_l: Node3D
var _lid_bot_r: Node3D
var _brow_l: Node3D
var _brow_r: Node3D
var _lip_u: MeshInstance3D
var _lip_l: MeshInstance3D
var _tongue: MeshInstance3D
var _sweat: MeshInstance3D

# Full 3D arm IK chain (shoulder -> upper arm -> elbow -> forearm -> cuff -> wrist -> palm -> 5 fingers)
const UPPER_LEN := 0.245
const FORE_LEN := 0.265
var _shoulder_anchors: Array[Vector3] = [Vector3(-0.194, 0.415, 0.0), Vector3(0.194, 0.415, 0.0)]
var _upper_nodes: Array[Node3D] = []
var _elbow_nodes: Array[Node3D] = []
var _fore_nodes: Array[Node3D] = []
var _vein_nodes: Array[MeshInstance3D] = []
var _hand_roots: Array[Node3D] = []
var _finger_pivots: Array = [[], []]
var _thumb_pivots: Array = [[], []]
var _gol_nodes: Array[MeshInstance3D] = []
var _shadow_nodes: Array[MeshInstance3D] = []
var _ring_nodes: Array[MeshInstance3D] = []

var _rest_wrist_pos: Array[Vector3] = [Vector3(-0.195, 0.140, 0.365), Vector3(0.195, 0.140, 0.365)]
var _wrist_targets: Array[Vector3] = [Vector3(-0.195, 0.140, 0.365), Vector3(0.195, 0.140, 0.365)]
var _wrist_extra_offset: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var _wrist_extra_rot: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]

# Tell state (matches ClueEngine exact contract!)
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
var _pulse_phase: float = 0.0
var _look_smooth := Vector2.ZERO
var _wander_target := Vector2.ZERO
var _wander_timer := 2.2
var _micro_timer: float = 0.0
var _micro_data: Dictionary = {}

static func _ensure_assets() -> void:
	if _cache_ok:
		return
	_skin_shader = load("res://shaders/skin_sss.gdshader")
	_nrm_skin = load("res://assets/textures/proc_skin_normal.png")
	_nrm_hair = load("res://assets/textures/proc_hair_normal.png")
	_nrm_cloth = load("res://assets/textures/proc_cloth_normal.png")
	_mesh_vest = load("res://assets/models/torso_vest.obj")
	_mesh_palm = load("res://assets/models/hand_palm_anat.obj")
	for k in ["farhad", "kamal", "sasan"]:
		_head_meshes[k] = load("res://assets/models/head_%s.obj" % k)
		_hair_meshes[k] = load("res://assets/models/hair_%s.obj" % k)
	for k in ["kamal", "farhad"]:
		_beard_meshes[k] = load("res://assets/models/beard_%s.obj" % k)
		_mustache_meshes[k] = load("res://assets/models/mustache_%s.obj" % k)
	_cache_ok = true

func _ready() -> void:
	_ensure_assets()
	_setup_preset()
	_init_materials()
	_build_skeleton()
	reset_tells()

func _setup_preset() -> void:
	if char_idx == 0:
		display_name = "فرهاد"
		role_label = "یار خونسرد"
		is_master = false
		_char_key = "farhad"
		_skin_col = Color(0.76, 0.58, 0.45)
		_hair_col = Color(0.10, 0.08, 0.07)
		_beard_col = Color(0.12, 0.10, 0.09)
		_iris_col = Color(0.24, 0.40, 0.25)
		_vest_col = Color(0.12, 0.19, 0.31)
		_accent_col = Color(0.68, 0.55, 0.32)
		_shirt_col = Color(0.78, 0.75, 0.70)
		_has_beard = true
		_has_silver = false
	elif char_idx == 1:
		display_name = "استاد کمال"
		role_label = "استاد"
		is_master = true
		_char_key = "kamal"
		_skin_col = Color(0.72, 0.53, 0.40)
		_hair_col = Color(0.24, 0.23, 0.24)
		_beard_col = Color(0.76, 0.76, 0.80) # crisp silver-white master beard!
		_iris_col = Color(0.29, 0.17, 0.09)
		_vest_col = Color(0.36, 0.09, 0.10)
		_accent_col = Color(0.84, 0.64, 0.26)
		_shirt_col = Color(0.80, 0.75, 0.67)
		_has_beard = true
		_has_silver = true
	else:
		display_name = "ساسان"
		role_label = "یار چابک"
		is_master = false
		_char_key = "sasan"
		_skin_col = Color(0.80, 0.61, 0.47)
		_hair_col = Color(0.15, 0.10, 0.07)
		_beard_col = Color(0.18, 0.13, 0.10)
		_iris_col = Color(0.26, 0.16, 0.09)
		_vest_col = Color(0.15, 0.29, 0.22)
		_accent_col = Color(0.76, 0.62, 0.34)
		_shirt_col = Color(0.80, 0.76, 0.69)
		_has_beard = false
		_has_silver = false

func _make_skin_mat(col: Color) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = _skin_shader
	m.set_shader_parameter("skin_color", col)
	m.set_shader_parameter("normal_tex", _nrm_skin)
	m.set_shader_parameter("normal_scale", 0.36)
	m.set_shader_parameter("roughness_base", 0.48)
	m.set_shader_parameter("sss_strength", 0.56)
	return m

func _init_materials() -> void:
	_mat_head = _make_skin_mat(_skin_col)
	_mat_body_skin = _make_skin_mat(_skin_col)

	_mat_lip = StandardMaterial3D.new()
	_mat_lip.albedo_color = _skin_col.lerp(Color(0.55, 0.27, 0.25), 0.55)
	_mat_lip.roughness = 0.38
	_mat_lip.rim_enabled = true; _mat_lip.rim = 0.22

	_mat_hair = StandardMaterial3D.new()
	_mat_hair.albedo_color = _hair_col
	_mat_hair.normal_enabled = true; _mat_hair.normal_texture = _nrm_hair; _mat_hair.normal_scale = 0.72
	_mat_hair.roughness = 0.58; _mat_hair.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mat_hair.rim_enabled = true; _mat_hair.rim = 0.26

	_mat_beard = StandardMaterial3D.new()
	_mat_beard.albedo_color = _beard_col
	_mat_beard.normal_enabled = true; _mat_beard.normal_texture = _nrm_hair; _mat_beard.normal_scale = 0.85
	_mat_beard.roughness = 0.68; _mat_beard.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mat_beard.rim_enabled = true; _mat_beard.rim = 0.30

	_mat_vest = StandardMaterial3D.new()
	_mat_vest.albedo_color = _vest_col
	_mat_vest.normal_enabled = true; _mat_vest.normal_texture = _nrm_cloth; _mat_vest.normal_scale = 0.28
	_mat_vest.roughness = 0.88; _mat_vest.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mat_vest.rim_enabled = true; _mat_vest.rim = 0.18

	_mat_shirt = StandardMaterial3D.new()
	_mat_shirt.albedo_color = _shirt_col
	_mat_shirt.normal_enabled = true; _mat_shirt.normal_texture = _nrm_cloth; _mat_shirt.normal_scale = 0.12
	_mat_shirt.roughness = 0.90

	_mat_accent = StandardMaterial3D.new()
	_mat_accent.albedo_color = _accent_col; _mat_accent.metallic = 0.72; _mat_accent.roughness = 0.30

	_mat_nail = StandardMaterial3D.new()
	_mat_nail.albedo_color = _skin_col.lerp(Color(0.95, 0.84, 0.78), 0.58)
	_mat_nail.roughness = 0.22

	_mat_eye = StandardMaterial3D.new()
	_mat_eye.albedo_texture = MeshBuilder3D.make_iris_texture(_iris_col, 0.34)
	_mat_eye.roughness = 0.12

	_mat_vein = StandardMaterial3D.new()
	_mat_vein.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mat_vein.albedo_color = Color(0.28, 0.36, 0.56, 0.0)

	_mat_neck_vein = StandardMaterial3D.new()
	_mat_neck_vein.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mat_neck_vein.albedo_color = Color(0.76, 0.24, 0.24, 0.0)

	_mat_gol = StandardMaterial3D.new()
	_mat_gol.albedo_color = Color(0.96, 0.76, 0.24)
	_mat_gol.metallic = 0.90; _mat_gol.roughness = 0.15
	_mat_gol.emission_enabled = true; _mat_gol.emission = Color(1.0, 0.74, 0.20)
	_mat_gol.emission_energy_multiplier = 0.95

	_mat_knuckle.clear()
	_mat_ring.clear()
	for s in range(2):
		_mat_knuckle.append(_make_skin_mat(_skin_col))
		var mr := StandardMaterial3D.new()
		mr.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mr.albedo_color = Color(1.0, 0.84, 0.32, 0.0)
		mr.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_mat_ring.append(mr)

func _add_m(parent: Node3D, mesh: Mesh, mat: Material, pos: Vector3 = Vector3.ZERO, rot: Vector3 = Vector3.ZERO, scl: Vector3 = Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.rotation = rot
	mi.scale = scl
	parent.add_child(mi)
	return mi

func _build_skeleton() -> void:
	_body_root = Node3D.new()
	add_child(_body_root)

	# 1. CONTINUOUS SCULPTED 3D TORSO & TAILORED PERSIAN WAISTCOAT
	_torso_pivot = Node3D.new()
	_torso_pivot.position = Vector3(0, 0.22, 0.0)
	_body_root.add_child(_torso_pivot)
	_add_m(_torso_pivot, _mesh_vest, _mat_vest)

	# Recessed clean linen shirt V-neck inset + snug low collar band
	var v_m := CylinderMesh.new(); v_m.top_radius = 0.068; v_m.bottom_radius = 0.025; v_m.height = 0.20
	_add_m(_torso_pivot, v_m, _mat_shirt, Vector3(0, 0.165, 0.072), Vector3(0.18, 0, 0), Vector3(1.0, 1.0, 0.45))

	var col_m := CylinderMesh.new(); col_m.top_radius = 0.068; col_m.bottom_radius = 0.078; col_m.height = 0.044
	_add_m(_torso_pivot, col_m, _mat_shirt, Vector3(0, 0.270, 0.008))

	# Subtle embroidered gold V-neck piping & flat buttons
	for side in [-1.0, 1.0]:
		var tm := BoxMesh.new(); tm.size = Vector3(0.008, 0.21, 0.006)
		_add_m(_torso_pivot, tm, _mat_accent, Vector3(side * 0.036, 0.165, 0.118), Vector3(-0.08, -side * 0.16, -side * 0.28))
	var bm := CylinderMesh.new(); bm.top_radius = 0.008; bm.bottom_radius = 0.008; bm.height = 0.006
	for by in [0.045, -0.020]:
		_add_m(_torso_pivot, bm, _mat_accent, Vector3(0, by, 0.128), Vector3(PI * 0.5, 0, 0))
	if is_master:
		var br := TorusMesh.new(); br.inner_radius = 0.013; br.outer_radius = 0.019
		_add_m(_torso_pivot, br, _mat_accent, Vector3(0.095, 0.165, 0.116), Vector3(PI * 0.5, 0, 0))

	# 2. SCULPTED 3D NECK (Swallow + Carotid Pulse!)
	_neck_pivot = Node3D.new()
	_neck_pivot.position = Vector3(0, 0.495, 0.010)
	_body_root.add_child(_neck_pivot)
	_add_m(_neck_pivot, MeshBuilder3D.make_tapered_limb_mesh(0.056, 0.064, 0.120), _mat_body_skin, Vector3(0, 0.095, 0.0))

	var am := SphereMesh.new(); am.radius = 0.013; am.height = 0.020
	_adams_apple = _add_m(_neck_pivot, am, _mat_body_skin, Vector3(0, 0.032, 0.054))
	var vm := CapsuleMesh.new(); vm.radius = 0.004; vm.height = 0.040
	_neck_pulse_node = _add_m(_neck_pivot, vm, _mat_neck_vein, Vector3(0.040, 0.032, 0.040), Vector3(0, 0, 0.15))

	# 3. CONTINUOUS SCULPTED 3D HEAD (6,336 smooth vertices — ZERO photos!)
	_head_pivot = Node3D.new()
	_head_pivot.position = Vector3(0, 0.642, 0.018)
	_body_root.add_child(_head_pivot)
	_add_m(_head_pivot, _head_meshes[_char_key], _mat_head)

	# Continuous sculpted 3D hair shell!
	_add_m(_head_pivot, _hair_meshes[_char_key], _mat_hair)

	# Continuous sculpted 3D beard & mustache shells!
	if _has_beard:
		_add_m(_head_pivot, _beard_meshes[_char_key], _mat_beard)
		_add_m(_head_pivot, _mustache_meshes[_char_key], _mat_beard)

	# Real 3D Eyeballs recessed neatly inside the head's widened sculpted orbital sockets!
	var el := _build_eye(Vector3(-0.032, 0.008, 0.080), -1.0)
	_eye_l = el[0]; _lid_top_l = el[1]; _lid_bot_l = el[2]; _pupil_l = el[3]
	var er := _build_eye(Vector3(0.032, 0.008, 0.080), 1.0)
	_eye_r = er[0]; _lid_top_r = er[1]; _lid_bot_r = er[2]; _pupil_r = er[3]

	# Sculpted full arched 3D eyebrows positioned cleanly OUTSIDE the brow ridge!
	_brow_l = _build_brow(Vector3(-0.033, 0.032, 0.106), -1.0)
	_brow_r = _build_brow(Vector3(0.033, 0.032, 0.106), 1.0)

	# Tinted natural sculpted lip highlights hugging the carved mouth seam!
	var lum := CapsuleMesh.new(); lum.radius = 0.0046; lum.height = 0.036
	_lip_u = _add_m(_head_pivot, lum, _mat_lip, Vector3(0, -0.059, 0.090), Vector3(0, 0, PI * 0.5), Vector3(0.85, 1.0, 0.72))
	var llm := CapsuleMesh.new(); llm.radius = 0.0056; llm.height = 0.034
	_lip_l = _add_m(_head_pivot, llm, _mat_lip, Vector3(0, -0.068, 0.092), Vector3(0, 0, PI * 0.5), Vector3(0.95, 1.0, 0.78))

	var tm := SphereMesh.new(); tm.radius = 0.007; tm.height = 0.009
	_tongue = _add_m(_head_pivot, tm, MeshBuilder3D.make_skin_material(Color(0.82, 0.36, 0.36), 0.25), Vector3(0, -0.063, 0.098))
	_tongue.visible = false

	# Temple sweat drop
	var sm := SphereMesh.new(); sm.radius = 0.005; sm.height = 0.014
	var sw_mat := StandardMaterial3D.new()
	sw_mat.albedo_color = Color(0.88, 0.96, 1.0, 0.85)
	sw_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; sw_mat.roughness = 0.05
	_sweat = _add_m(_head_pivot, sm, sw_mat, Vector3(0.072, 0.030, 0.056))
	_sweat.visible = false

	# 4. FULL 3D ARTICULATED ARMS (SHOULDER -> ELBOW -> FOREARM -> CUFF -> PALM -> 5 FINGERS!)
	for s in range(2):
		_build_arm(s)

func _build_eye(pos: Vector3, side: float) -> Array:
	var socket := Node3D.new(); socket.position = pos; _head_pivot.add_child(socket)
	var piv := Node3D.new(); socket.add_child(piv)

	var ball := SphereMesh.new(); ball.radius = 0.0170; ball.height = 0.034; ball.radial_segments = 24; ball.rings = 16
	_add_m(piv, ball, _mat_eye, Vector3.ZERO, Vector3(0, -PI * 0.5, 0))

	var pm := SphereMesh.new(); pm.radius = 0.0042; pm.height = 0.0085
	var pmat := StandardMaterial3D.new(); pmat.albedo_color = Color(0.02, 0.018, 0.018); pmat.roughness = 0.06
	var pupil := _add_m(piv, pm, pmat, Vector3(0, 0, 0.0160), Vector3.ZERO, Vector3(1, 1, 0.25))

	# Natural hooded upper & lower eyelids (cover top 25% of iris!)
	var lt := Node3D.new(); lt.rotation.x = -0.34; socket.add_child(lt)
	var ltm := SphereMesh.new(); ltm.radius = 0.0192; ltm.height = 0.020; ltm.radial_segments = 20; ltm.rings = 8
	_add_m(lt, ltm, _mat_head, Vector3(0, 0.0095, 0.001))
	var lash := CapsuleMesh.new(); lash.radius = 0.0020; lash.height = 0.031
	_add_m(lt, lash, _mat_hair, Vector3(0, 0.0018, 0.0175), Vector3(0, 0, PI * 0.5 + side * 0.04))

	var lb := Node3D.new(); lb.rotation.x = 0.26; socket.add_child(lb)
	var lbm := SphereMesh.new(); lbm.radius = 0.0190; lbm.height = 0.017; lbm.radial_segments = 20; lbm.rings = 8
	_add_m(lb, lbm, _mat_head, Vector3(0, -0.0095, 0.001))

	return [piv, lt, lb, pupil]

func _build_brow(pos: Vector3, side: float) -> Node3D:
	var b := Node3D.new(); b.position = pos; _head_pivot.add_child(b)
	var mat := _mat_hair if not _has_silver else MeshBuilder3D.make_hair_material(Color(0.28, 0.27, 0.28), 0.65)
	var m1 := CapsuleMesh.new(); m1.radius = 0.0052 if is_master else 0.0045; m1.height = 0.028
	var m2 := CapsuleMesh.new(); m2.radius = 0.0036 if is_master else 0.0032; m2.height = 0.020
	_add_m(b, m1, mat, Vector3(-side * 0.007, 0.001, 0.0), Vector3(0, side * 0.16, PI * 0.5 - side * 0.08))
	_add_m(b, m2, mat, Vector3(side * 0.013, -0.002, -0.006), Vector3(0, side * 0.34, PI * 0.5 + side * 0.22))
	return b

func _build_arm(side: int) -> void:
	# Seamless shoulder cap tucked directly into vest shoulder!
	var sh_m := SphereMesh.new(); sh_m.radius = 0.056; sh_m.height = 0.112
	_add_m(_body_root, sh_m, _mat_shirt, _shoulder_anchors[side])

	var upper := Node3D.new(); _body_root.add_child(upper)
	_add_m(upper, MeshBuilder3D.make_tapered_limb_mesh(0.052, 0.044, UPPER_LEN), _mat_shirt)
	_upper_nodes.append(upper)

	var elbow := Node3D.new(); _body_root.add_child(elbow)
	var em := SphereMesh.new(); em.radius = 0.044; em.height = 0.088
	_add_m(elbow, em, _mat_shirt)
	_elbow_nodes.append(elbow)

	var fore := Node3D.new(); _body_root.add_child(fore)
	_add_m(fore, MeshBuilder3D.make_tapered_limb_mesh(0.044, 0.038, FORE_LEN * 0.72), _mat_shirt)
	var cuff := CylinderMesh.new(); cuff.top_radius = 0.042; cuff.bottom_radius = 0.040; cuff.height = 0.036
	_add_m(fore, cuff, _mat_shirt, Vector3(0, -FORE_LEN * 0.70, 0))
	_add_m(fore, MeshBuilder3D.make_tapered_limb_mesh(0.034, 0.030, FORE_LEN * 0.32), _mat_body_skin, Vector3(0, -FORE_LEN * 0.69, 0))

	var vm := CapsuleMesh.new(); vm.radius = 0.0038; vm.height = 0.064
	_vein_nodes.append(_add_m(fore, vm, _mat_vein, Vector3(0.006, -FORE_LEN * 0.85, 0.028)))
	_fore_nodes.append(fore)

	# Sculpted Anatomical 3D Hand (ZERO photos!)
	var hand := Node3D.new(); _body_root.add_child(hand); _hand_roots.append(hand)
	var flip_x := 1.0 if side == 0 else -1.0 # thumb side (+X in palm mesh) faces INNER centerline!
	_add_m(hand, _mesh_palm, _mat_body_skin, Vector3.ZERO, Vector3.ZERO, Vector3(flip_x, 1.0, 1.0))

	var f_xs := [flip_x * 0.032, flip_x * 0.011, -flip_x * 0.010, -flip_x * 0.030]
	var f_zs := [0.090, 0.096, 0.090, 0.080]
	var f_lens := [0.044, 0.050, 0.046, 0.036]
	var f_rads := [0.0108, 0.0114, 0.0106, 0.0090]

	for i in range(4):
		var km := SphereMesh.new(); km.radius = f_rads[i] * 1.18; km.height = f_rads[i] * 1.6
		_add_m(hand, km, _mat_knuckle[side], Vector3(f_xs[i], 0.007, f_zs[i] - 0.004))

		var mcp := Node3D.new(); mcp.position = Vector3(f_xs[i], 0.002, f_zs[i]); hand.add_child(mcp)
		_add_m(mcp, MeshBuilder3D.make_tapered_limb_mesh(f_rads[i], f_rads[i] * 0.88, f_lens[i]), _mat_knuckle[side], Vector3.ZERO, Vector3(-PI * 0.5, 0, 0))

		var pip := Node3D.new(); pip.position = Vector3(0, 0, f_lens[i]); mcp.add_child(pip)
		_add_m(pip, MeshBuilder3D.make_tapered_limb_mesh(f_rads[i] * 0.88, f_rads[i] * 0.78, f_lens[i] * 0.70), _mat_body_skin, Vector3.ZERO, Vector3(-PI * 0.5, 0, 0))

		var dip := Node3D.new(); dip.position = Vector3(0, 0, f_lens[i] * 0.70); pip.add_child(dip)
		_add_m(dip, MeshBuilder3D.make_tapered_limb_mesh(f_rads[i] * 0.78, f_rads[i] * 0.64, f_lens[i] * 0.56), _mat_body_skin, Vector3.ZERO, Vector3(-PI * 0.5, 0, 0))
		# Fingertip & realistic fingernail plate!
		var tip := SphereMesh.new(); tip.radius = f_rads[i] * 0.66; tip.height = f_rads[i] * 1.32
		_add_m(dip, tip, _mat_body_skin, Vector3(0, 0, f_lens[i] * 0.54))
		var nail := BoxMesh.new(); nail.size = Vector3(f_rads[i] * 0.92, 0.003, f_rads[i] * 0.95)
		_add_m(dip, nail, _mat_nail, Vector3(0, f_rads[i] * 0.52, f_lens[i] * 0.36))

		_finger_pivots[side].append([mcp, pip, dip])

	# Opposable 2-joint 3D Thumb + thumbnail
	var tb := Node3D.new(); tb.position = Vector3(flip_x * 0.042, -0.002, 0.044); hand.add_child(tb)
	_add_m(tb, MeshBuilder3D.make_tapered_limb_mesh(0.0135, 0.0115, 0.044), _mat_body_skin, Vector3.ZERO, Vector3(-PI * 0.5, 0, 0))
	var tm := Node3D.new(); tm.position = Vector3(0, 0, 0.042); tb.add_child(tm)
	_add_m(tm, MeshBuilder3D.make_tapered_limb_mesh(0.0115, 0.0095, 0.036), _mat_body_skin, Vector3.ZERO, Vector3(-PI * 0.5, 0, 0))
	var ttip := SphereMesh.new(); ttip.radius = 0.0096; ttip.height = 0.018
	_add_m(tm, ttip, _mat_body_skin, Vector3(0, 0, 0.034))
	var tnail := BoxMesh.new(); tnail.size = Vector3(0.011, 0.003, 0.012)
	_add_m(tm, tnail, _mat_nail, Vector3(0, 0.007, 0.022))
	_thumb_pivots[side] = [tb, tm]

	# Gleaming 3D Golden Pearl «گل»
	var gm := SphereMesh.new(); gm.radius = 0.022; gm.height = 0.044; gm.radial_segments = 24; gm.rings = 16
	var gn := _add_m(hand, gm, _mat_gol, Vector3(0, -0.024, 0.062))
	gn.visible = false; _gol_nodes.append(gn)

	# Grounded shadow & highlight ring cleanly on table surface BELOW fingers!
	var sm := CylinderMesh.new(); sm.top_radius = 0.088; sm.bottom_radius = 0.088; sm.height = 0.004
	var smat := StandardMaterial3D.new(); smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	smat.albedo_color = Color(0.02, 0.01, 0.005, 0.48); smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_shadow_nodes.append(_add_m(_body_root, sm, smat))

	var rm := TorusMesh.new(); rm.inner_radius = 0.086; rm.outer_radius = 0.100
	_ring_nodes.append(_add_m(_body_root, rm, _mat_ring[side]))

# ==============================================================================
# ANALYTIC 2-BONE ARM IK
# ==============================================================================

func _solve_arm_ik(side: int, wp: Vector3, rot_ex: Vector3, palm_up: float) -> void:
	var dir := -1.0 if side == 0 else 1.0
	var sh := _shoulder_anchors[side]
	var to_w := wp - sh
	var dist := clampf(to_w.length(), 0.08, UPPER_LEN + FORE_LEN - 0.01)
	var fwd := to_w.normalized()
	var cos_a := clampf((UPPER_LEN * UPPER_LEN + dist * dist - FORE_LEN * FORE_LEN) / (2.0 * UPPER_LEN * dist), -1.0, 1.0)
	var sin_a := sqrt(maxf(0.0, 1.0 - cos_a * cos_a))
	var tuck := float(hand_tells[side].get("elbow_tuck", 0.0))
	var pole := Vector3(dir * (0.72 - tuck * 0.42), -0.68, -0.18).normalized()
	var bend := (pole - fwd * pole.dot(fwd)).normalized()
	var el := sh + fwd * (UPPER_LEN * cos_a) + bend * (UPPER_LEN * sin_a)

	_upper_nodes[side].position = sh; _align_neg_y_to(_upper_nodes[side], el - sh)
	_elbow_nodes[side].position = el
	_fore_nodes[side].position = el; _align_neg_y_to(_fore_nodes[side], wp - el)

	var h := _hand_roots[side]
	h.position = wp
	var wt := float(hand_tells[side].get("wrist_tilt", 0.0)) * (0.28 * -dir)
	h.rotation = Vector3(lerpf(0.08, -0.05, palm_up) + rot_ex.x, rot_ex.y, lerpf(wt, PI * dir, palm_up) + rot_ex.z)

	var ha := maxf(0.0, wp.y - _rest_wrist_pos[side].y)
	var ss := clampf(1.0 - ha * 1.4, 0.50, 1.06)
	_shadow_nodes[side].position = Vector3(wp.x, _rest_wrist_pos[side].y - 0.056, wp.z + 0.065)
	_shadow_nodes[side].scale = Vector3(ss, 1.0, ss)
	_ring_nodes[side].position = Vector3(wp.x, _rest_wrist_pos[side].y - 0.050, wp.z + 0.065)

func _align_neg_y_to(node: Node3D, dir_vec: Vector3) -> void:
	var nlen := dir_vec.length()
	if nlen < 0.001: return
	var y_axis := -(dir_vec / nlen)
	var up_ref := Vector3.FORWARD if absf(y_axis.dot(Vector3.UP)) > 0.92 else Vector3.UP
	var x_axis := up_ref.cross(y_axis).normalized()
	var z_axis := x_axis.cross(y_axis).normalized()
	node.basis = Basis(x_axis, y_axis, z_axis)

# ==============================================================================
# PUBLIC API & LIVE MICRO-EXPRESSION UPDATE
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
	return to_global(_wrist_targets[side] + Vector3(0.0, 0.0, 0.06))

func get_body_world_center() -> Vector3:
	return to_global(Vector3(0, 0.42, 0.05))

func get_head_world_center() -> Vector3:
	return to_global(Vector3(0, 0.65, 0.04))

func _eff(key: String) -> float:
	var base: float = float(face_tells.get(key, 0.0))
	if _micro_timer > 0.0 and _micro_data.has(key):
		return clampf(base + float(_micro_data[key]) * sin(clampf(_micro_timer / 0.95, 0.0, 1.0) * PI), 0.0, 1.0)
	return base

func _process(delta: float) -> void:
	_t += delta
	_pulse_phase += delta * (4.5 + _eff("neck_pulse") * 5.2)

	var breath := sin(_t * (1.7 + _eff("fast_breath") * 2.2) + char_idx * 1.4) * (1.0 - _eff("breath_hold") * 0.85) * (0.007 + _eff("fast_breath") * 0.007)
	_body_root.position = Vector3(_eff("torso_lean") * 0.025 + anim_torso_lean_x, breath, 0.0)
	_body_root.rotation.y = anim_body_yaw

	_wander_timer -= delta
	if _wander_timer <= 0.0:
		_wander_timer = randf_range(1.7, 3.8)
		_wander_target = Vector2(randf_range(-0.14, 0.14), randf_range(-0.06, 0.08))
	_look_smooth = _look_smooth.lerp(_desired_eye_look(), clampf(delta * 7.5, 0.0, 1.0))

	_head_pivot.rotation = Vector3(-0.02 + _eff("head_defend") * 0.06, _look_smooth.x * 0.13 + anim_head_yaw, _eff("head_tilt") * 0.08)

	if _micro_timer > 0.0: _micro_timer = maxf(0.0, _micro_timer - delta)
	if _swallow_t > 0.0: _swallow_t = maxf(0.0, _swallow_t - delta * 1.3)
	if _lip_lick_t > 0.0: _lip_lick_t = maxf(0.0, _lip_lick_t - delta * 1.5)
	if float(face_tells["throat_swallow"]) > 0.3 and _swallow_t <= 0.0 and fmod(_t + char_idx * 1.9, 4.1) < delta: _swallow_t = 1.0
	if float(face_tells["lip_lick"]) > 0.3 and _lip_lick_t <= 0.0 and fmod(_t + char_idx * 1.3, 4.5) < delta: _lip_lick_t = 1.0

	if _eff("blink_freeze") > 0.45:
		_blink_amount = move_toward(_blink_amount, 0.0, delta * 10.0)
	else:
		_blink_timer -= delta * (1.0 + _eff("rapid_blink") * 2.4)
		if _blink_timer <= 0.0 and not _is_blinking:
			_is_blinking = true; _blink_phase = 0.0
		if _is_blinking:
			_blink_phase += delta * 11.5
			if _blink_phase >= PI:
				_is_blinking = false; _blink_amount = 0.0
				_blink_timer = randf_range(2.2, 4.4) / (1.0 + _eff("rapid_blink") * 2.1)
			else:
				_blink_amount = pow(sin(_blink_phase), 0.72)

	# Shader live skin micro-expressions (cheek blush!)
	_mat_head.set_shader_parameter("blush_amount", _eff("cheek_flush"))

	# Eyes, pupils, hooded lids, brows
	_eye_l.rotation = Vector3(_look_smooth.y * 0.22, _look_smooth.x * 0.30, 0.0)
	_eye_r.rotation = _eye_l.rotation
	var psc := 1.0 + _eff("pupil_dilate") * 0.68
	_pupil_l.scale = Vector3(psc, psc, 0.25); _pupil_r.scale = _pupil_l.scale

	var lta := lerpf(-0.34, 0.36, _blink_amount)
	var lba := lerpf(0.26, -0.18, _eff("eye_squint") * 0.75 + _eff("real_smile") * 0.42 + _blink_amount * 0.35)
	_lid_top_l.rotation.x = lta; _lid_top_r.rotation.x = lta
	_lid_bot_l.rotation.x = lba; _lid_bot_r.rotation.x = lba

	var fl := _eff("eyebrow_flash"); var fu := _eff("brow_furrow")
	_brow_l.position.y = 0.032 + fl * 0.008 - fu * 0.004; _brow_r.position.y = _brow_l.position.y
	_brow_l.rotation.z = -fu * 0.22 + fl * 0.08; _brow_r.rotation.z = fu * 0.22 - fl * 0.08

	# Lips, lip press, pale ring, lip lick
	var lpress := _eff("lip_press"); var lpale := _eff("lip_pale"); var sm := _eff("fake_smile") + _eff("real_smile")
	_mat_lip.albedo_color = _skin_col.lerp(Color(0.55, 0.27, 0.25), 0.55).lerp(Color(0.84, 0.70, 0.60), lpale * 0.55)
	_lip_u.scale = Vector3(0.85 - lpress * 0.32, 1.0 + sm * 0.14, 0.72)
	_lip_l.scale = Vector3(0.95 - lpress * 0.36, 1.0 + sm * 0.12, 0.78)
	_tongue.visible = (_lip_lick_t > 0.08)
	if _tongue.visible: _tongue.position.x = sin(_lip_lick_t * PI * 1.3) * 0.013

	_adams_apple.position.y = 0.032 - sin(_swallow_t * PI) * 0.020
	_mat_neck_vein.albedo_color.a = _eff("neck_pulse") * (0.22 + pow(maxf(0.0, sin(_pulse_phase)), 4.0) * 0.55)

	_sweat.visible = (_eff("sweat_drop") > 0.12)
	if _sweat.visible: _sweat.position.y = 0.036 - fmod(_t * 0.022, 0.048) * _eff("sweat_drop")

	# Body hover highlight during خالی‌بازی
	_mat_vest.emission_enabled = body_hovered
	if body_hovered:
		_mat_vest.emission = Color(0.18, 0.68, 0.66)
		_mat_vest.emission_energy_multiplier = 0.26

	# === FULL 3D ARMS & FINGER RIG ===
	for s in range(2):
		var ht: Dictionary = hand_tells[s]
		var jit := Vector3.ZERO
		if float(ht.get("hand_tremor", 0.0)) > 0.05 and hand_open[s] < 0.35:
			jit = Vector3(sin(_t * 42.0 + s * 2.0), cos(_t * 36.0 + char_idx) * 0.4, 0.0) * (0.005 * float(ht.get("hand_tremor", 0.0)))
		_shoulder_anchors[s].y = 0.415 + float(ht.get("shoulder_tense", 0.0)) * 0.020
		_wrist_targets[s] = _rest_wrist_pos[s] + Vector3(0, -float(ht.get("weight_drop", 0.0)) * 0.015, -float(ht.get("closer_body", 0.0)) * 0.036) + _wrist_extra_offset[s] + jit
		_solve_arm_ik(s, _wrist_targets[s], _wrist_extra_rot[s], hand_open[s])

		var op := hand_open[s]
		var sq := float(ht.get("finger_squeeze", 0.0))
		var curl1 := lerpf(1.26, 0.06, op)
		var curl2 := lerpf(1.48, 0.05, op)
		var curl3 := lerpf(1.12, 0.04, op)
		var spread := lerpf(0.0, 0.14, op) - sq * 0.04
		for i in range(4):
			var pivs: Array = _finger_pivots[s][i]
			pivs[0].rotation = Vector3(curl1, (i - 1.5) * spread * (-1.0 if s == 0 else 1.0), 0.0)
			pivs[1].rotation = Vector3(curl2, 0.0, 0.0)
			pivs[2].rotation = Vector3(curl3, 0.0, 0.0)

		var tl := float(ht.get("thumb_lock", 0.0))
		var ts := 1.0 if s == 0 else -1.0
		var tp: Array = _thumb_pivots[s]
		tp[0].rotation = Vector3(lerpf(lerpf(0.68, 1.08, tl), 0.08, op), lerpf(lerpf(ts * 0.28, -ts * 0.92, tl), ts * 0.85, op), 0.0)
		tp[1].rotation = Vector3(lerpf(lerpf(0.58, 0.96, tl), 0.05, op), 0.0, 0.0)

		# Live SSS shader knuckle blanching!
		_mat_knuckle[s].set_shader_parameter("blanch_amount", float(ht.get("knuckle_blanch", 0.0)))

		var wv := float(ht.get("wrist_vein", 0.0))
		_vein_nodes[s].visible = (wv > 0.12)
		if _vein_nodes[s].visible:
			_mat_vein.albedo_color.a = wv * 0.72

		_gol_nodes[s].visible = (hand_has_gol[s] and op > 0.42)
		if _gol_nodes[s].visible:
			_gol_nodes[s].scale = Vector3.ONE * ((1.28 if is_shahgol_round else 1.0) * (1.0 + sin(_t * 6.5) * 0.08))
			_mat_gol.albedo_color = Color(0.94, 0.22, 0.24) if is_shahgol_round else Color(0.96, 0.76, 0.24)
			_mat_gol.emission = Color(1.0, 0.28, 0.24) if is_shahgol_round else Color(1.0, 0.74, 0.18)

		hand_probed_flash[s] = maxf(0.0, hand_probed_flash[s] - delta * 1.8)
		hand_win_glow[s] = maxf(0.0, hand_win_glow[s] - delta * 0.5)
		if hand_win_glow[s] > 0.05 or debug_mark_hand[s]:
			_mat_ring[s].albedo_color = Color(1.0, 0.84, 0.24, 0.88 + sin(_t * 7.0) * 0.12)
		elif hand_probed_flash[s] > 0.05:
			_mat_ring[s].albedo_color = Color(0.24, 0.88, 0.86, hand_probed_flash[s])
		elif hand_hovered_state[s] and not hand_eliminated[s]:
			_mat_ring[s].albedo_color = Color(1.0, 0.85, 0.36, 0.90)
		elif body_hovered:
			_mat_ring[s].albedo_color = Color(0.24, 0.84, 0.82, 0.72)
		else:
			_mat_ring[s].albedo_color = Color(1.0, 0.84, 0.32, 0.0)

	if speech_timer > 0.0:
		speech_timer -= delta
		if speech_timer < 0.45: speech_alpha = maxf(0.0, speech_timer / 0.45)
	else:
		speech_alpha = move_toward(speech_alpha, 0.0, delta * 3.0)

func _desired_eye_look() -> Vector2:
	var base_look: Vector2 = face_tells.get("gaze_target", Vector2.ZERO)
	if bool(face_tells.get("gaze_dart_active", false)):
		if fmod(_t + char_idx * 1.05, 3.3) < 0.76:
			base_look = face_tells.get("gaze_dart_to", Vector2.ZERO)
	if _micro_timer > 0.0 and _micro_data.has("gaze_dart_to"):
		base_look = _micro_data["gaze_dart_to"]
	var v := base_look + _wander_target * (1.0 - _eff("stare_overcontrol"))
	return Vector2(clampf(v.x, -1.0, 1.0), clampf(v.y, -1.0, 1.0))
