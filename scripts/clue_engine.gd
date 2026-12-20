class_name ClueEngine
extends RefCounted

## Connects all 50 Gol-giri clues and 50 Ostad tricks directly to the 3 CharacterRigs.
## Generates honest tell clusters on the real Gol hand + realistic Ostad decoys/bluffs!

const REAL_CLUES_BY_DIFF := [
	# Beginner: very clear, classic physical & face tells
	["thumb_lock", "knuckle_blanch", "hand_weight_drop", "jaw_clench", "lip_press", "throat_swallow", "shoulder_tense", "gaze_to_gol", "rapid_blink"],
	# Pro: adds subtle eye, cheek, wrist, breath & timing tells
	["thumb_lock", "knuckle_blanch", "wrist_vein", "hand_weight_drop", "hand_tremor", "wrist_tilt", "hand_closer_body",
	 "gaze_to_gol", "gaze_avoid_gol", "pupil_dilate", "rapid_blink", "blink_freeze", "eye_signal_team",
	 "jaw_clench", "lip_press", "eyebrow_flash", "cheek_flush", "lip_pale", "brow_furrow", "lip_lick",
	 "throat_swallow", "breath_hold", "fast_breath", "neck_pulse", "shoulder_tense", "torso_lean", "elbow_tuck", "sweat_drop"],
	# Grandmaster: subtle micro-expressions, fist bulge, fake smiles, nostril flare, finger squeeze!
	["thumb_lock", "knuckle_blanch", "wrist_vein", "hand_weight_drop", "hand_tremor", "wrist_tilt", "hand_closer_body", "fist_bulge_shadow", "over_rigid_fist", "finger_squeeze",
	 "gaze_avoid_gol", "pupil_dilate", "blink_freeze", "eye_squint", "stare_overcontrol", "eye_signal_team",
	 "jaw_clench", "lip_press", "eyebrow_flash", "cheek_flush", "cheek_twitch", "lip_pale", "fake_smile", "lip_lick", "nostril_flare",
	 "throat_swallow", "breath_hold", "fast_breath", "neck_pulse", "shoulder_tense", "torso_lean", "elbow_tuck", "sweat_drop"]
]

const MASTER_BLUFF_QUOTES := [
	"دست راست من که خیلی واضحه خالیه!",
	"مطمئنی این‌ور رو نمی‌خوای بزنی؟",
	"به دست‌های فرهاد خیلی دقت کن...",
	"این دست هیچ گلی توش نیست، خیالت راحت!",
	"ساسان خیلی ساکته، مشکوک نیست؟",
	"عجله نکن، چشمات رو ببند و دوباره ببین.",
	"من جای تو بودم این‌قدر زود تصمیم نمی‌گرفتم!",
	"این دفعه یه دستِ ساده زدم، سخت نگیر!"
]

const PROBE_LINES_GOL := [
	"اوهوم... مطمئنی؟",
	"فکر می‌کنی همینه؟",
	"خب... بزنش اگه جرأتشو داری!",
	"همین‌جوری حدس می‌زنی؟",
]

const PROBE_LINES_EMPTY := [
	"آره، دست خوبیه!",
	"اینجا رو بزن، ببین چی میشه.",
	"راحت باش، انتخاب خودته.",
	"پوچِ محض? یا نه؟",
]

static func generate_round(rigs: Array, difficulty: int, is_shahgol: bool) -> Dictionary:
	for r in rigs:
		r.reset_tells()
		r.is_shahgol_round = is_shahgol

	# 1. Pick real Gol holder (0..2) and side (0=screen-left, 1=screen-right)
	var gol_char: int = randi() % 3
	var gol_side: int = randi() % 2
	rigs[gol_char].hand_has_gol[gol_side] = true

	# 2. Pick decoy target (a different hand!)
	var decoy_char: int = (gol_char + 1 + (randi() % 2)) % 3
	var decoy_side: int = randi() % 2

	# 3. Choose strength & number of honest clues vs Ostad tricks
	var strength := 0.92 if difficulty == 0 else (0.72 if difficulty == 1 else 0.54)
	if is_shahgol:
		strength *= 0.86

	var clue_pool: Array = REAL_CLUES_BY_DIFF[clampi(difficulty, 0, 2)].duplicate()
	clue_pool.shuffle()

	var honest_count := 4 if difficulty == 0 else (3 if difficulty == 1 else 3)
	var chosen_clues: Array[String] = []
	var used_hints_fa: Array[String] = []
	var active_ostad_tricks: Array[String] = []

	# Pick honest clues ensuring mix of Hand + Face/Body so player learns cluster rule!
	var hand_picked := false
	var face_picked := false
	for key in clue_pool:
		if chosen_clues.size() >= honest_count:
			break
		var is_h := _is_hand_clue(key)
		if chosen_clues.size() == honest_count - 1 and not hand_picked and not is_h:
			continue
		if chosen_clues.size() == honest_count - 1 and not face_picked and is_h:
			continue
		chosen_clues.append(key)
		if is_h:
			hand_picked = true
		else:
			face_picked = true
		_apply_clue(rigs, gol_char, gol_side, key, strength * randf_range(0.88, 1.12))
		if GameData.tip_by_clue_key.has(key):
			var tip: Dictionary = GameData.tip_by_clue_key[key]
			used_hints_fa.append("• %s: %s" % [tip["title"], tip["short_hint"]])

	# Baseline subtle uniqueness so characters feel alive (not statues!)
	for i in range(3):
		if i != gol_char:
			rigs[i].face_tells["head_tilt"] = randf_range(-0.22, 0.22)
			rigs[i].face_tells["torso_lean"] = randf_range(-0.15, 0.15)
			rigs[i].face_tells["gaze_target"] = Vector2(randf_range(-0.2, 0.2), randf_range(-0.08, 0.12))

	# 4. Apply Ostad Misdirection / Decoy Tricks!
	var bluff_quote := ""
	var shuffle_style := "normal"

	if difficulty == 0:
		# Beginner: mild decoy gaze only 30% of the time
		if randf() < 0.30:
			active_ostad_tricks.append("gaze_misdirect")
			_apply_gaze_misdirect(rigs, gol_char, decoy_char, decoy_side, 0.55)
	elif difficulty == 1:
		# Pro: 1 authentic Ostad trick + occasional bluff quote
		var tricks := ["gaze_misdirect", "decoy_thumb_lock", "decoy_helper", "reverse_psych", "mirror_fists", "team_gaze_trap"]
		var tr: String = tricks[randi() % tricks.size()]
		active_ostad_tricks.append(tr)
		_apply_ostad_trick(rigs, gol_char, gol_side, decoy_char, decoy_side, tr, 0.65)
		if tr == "reverse_psych" or randf() < 0.45:
			bluff_quote = MASTER_BLUFF_QUOTES[randi() % MASTER_BLUFF_QUOTES.size()]
		shuffle_style = "pro"
	else:
		# Grandmaster: 2 stacked Ostad tricks!
		var tricks := ["gaze_misdirect", "decoy_thumb_lock", "decoy_helper", "reverse_psych", "mirror_fists", "team_gaze_trap", "smile_trap", "decoy_body_distance"]
		tricks.shuffle()
		for i in range(2):
			var tr: String = tricks[i]
			active_ostad_tricks.append(tr)
			_apply_ostad_trick(rigs, gol_char, gol_side, decoy_char, decoy_side, tr, 0.78)
		bluff_quote = MASTER_BLUFF_QUOTES[randi() % MASTER_BLUFF_QUOTES.size()]
		shuffle_style = "master"

	# Determine subtle tap timing/sound clue (tips 39 & 40)
	var gol_drop_quiet: bool = (difficulty <= 1) or (randf() < 0.72)
	if not gol_drop_quiet:
		active_ostad_tricks.append("silent_drop")

	return {
		"gol_char": gol_char,
		"gol_side": gol_side,
		"decoy_char": decoy_char,
		"decoy_side": decoy_side,
		"clues": chosen_clues,
		"hints_fa": used_hints_fa,
		"ostad_tricks": active_ostad_tricks,
		"bluff_quote": bluff_quote,
		"shuffle_style": shuffle_style,
		"gol_drop_quiet": gol_drop_quiet,
		"is_shahgol": is_shahgol,
	}

static func _is_hand_clue(key: String) -> bool:
	return key in [
		"thumb_lock", "knuckle_blanch", "wrist_vein", "hand_weight_drop",
		"hand_tremor", "wrist_tilt", "hand_closer_body", "fist_bulge_shadow",
		"over_rigid_fist", "finger_squeeze", "shoulder_tense", "elbow_tuck"
	]

static func _apply_clue(rigs: Array, c_idx: int, side: int, key: String, val: float) -> void:
	var r: Char3DRig = rigs[c_idx]
	var ht: Dictionary = r.hand_tells[side]
	var ft: Dictionary = r.face_tells
	val = clampf(val, 0.25, 1.0)
	match key:
		"thumb_lock": ht["thumb_lock"] = val
		"knuckle_blanch": ht["knuckle_blanch"] = val
		"wrist_vein": ht["wrist_vein"] = val
		"hand_weight_drop": ht["weight_drop"] = val
		"hand_tremor": ht["hand_tremor"] = val
		"wrist_tilt": ht["wrist_tilt"] = val
		"hand_closer_body": ht["closer_body"] = val
		"fist_bulge_shadow": ht["fist_bulge"] = val
		"over_rigid_fist": ht["over_rigid"] = val
		"finger_squeeze": ht["finger_squeeze"] = val
		"shoulder_tense": ht["shoulder_tense"] = val
		"elbow_tuck": ht["elbow_tuck"] = val
		"gaze_to_gol":
			ft["gaze_dart_active"] = true
			ft["gaze_dart_to"] = Vector2(-0.75 if side == 0 else 0.75, 0.85)
		"gaze_avoid_gol":
			ft["gaze_target"] = Vector2(0.75 if side == 0 else -0.75, -0.25)
		"eye_signal_team":
			var master_r: Char3DRig = rigs[1]
			if c_idx != 1:
				master_r.face_tells["gaze_dart_active"] = true
				master_r.face_tells["gaze_dart_to"] = Vector2(-0.92 if c_idx == 0 else 0.92, 0.1)
			else:
				ft["gaze_dart_active"] = true
				ft["gaze_dart_to"] = Vector2(-0.7 if side == 0 else 0.7, 0.85)
		"pupil_dilate": ft["pupil_dilate"] = val
		"rapid_blink": ft["rapid_blink"] = val
		"blink_freeze": ft["blink_freeze"] = val
		"eye_squint": ft["eye_squint"] = val
		"stare_overcontrol": ft["stare_overcontrol"] = val
		"jaw_clench": ft["jaw_clench"] = val
		"lip_press": ft["lip_press"] = val
		"lip_pale": ft["lip_pale"] = val
		"lip_lick": ft["lip_lick"] = val
		"eyebrow_flash": ft["eyebrow_flash"] = val * 0.82
		"brow_furrow": ft["brow_furrow"] = val
		"cheek_flush": ft["cheek_flush"] = val
		"cheek_twitch": ft["cheek_twitch"] = val
		"fake_smile": ft["fake_smile"] = val
		"nostril_flare": ft["nostril_flare"] = val
		"throat_swallow": ft["throat_swallow"] = val
		"breath_hold": ft["breath_hold"] = val
		"fast_breath": ft["fast_breath"] = val
		"neck_pulse": ft["neck_pulse"] = val
		"sweat_drop": ft["sweat_drop"] = val
		"torso_lean": ft["torso_lean"] = (-0.8 if side == 0 else 0.8) * val

static func _apply_ostad_trick(rigs: Array, gol_char: int, gol_side: int, decoy_char: int, decoy_side: int, trick: String, strength: float) -> void:
	match trick:
		"gaze_misdirect":
			_apply_gaze_misdirect(rigs, gol_char, decoy_char, decoy_side, strength)
		"decoy_thumb_lock":
			rigs[decoy_char].hand_tells[decoy_side]["thumb_lock"] = strength * 0.85
		"decoy_helper":
			if decoy_char != gol_char:
				rigs[decoy_char].face_tells["brow_furrow"] = strength * 0.72
				rigs[decoy_char].face_tells["rapid_blink"] = strength * 0.65
		"team_gaze_trap":
			for i in range(3):
				if i != decoy_char:
					var dx := -0.88 if decoy_char < i else 0.88
					rigs[i].face_tells["gaze_dart_active"] = true
					rigs[i].face_tells["gaze_dart_to"] = Vector2(dx, 0.25)
		"mirror_fists":
			# Mirror knuckle tension slightly onto the SAME char's empty hand
			var other := 1 - gol_side
			rigs[gol_char].hand_tells[other]["thumb_lock"] = maxf(float(rigs[gol_char].hand_tells[other]["thumb_lock"]), float(rigs[gol_char].hand_tells[gol_side]["thumb_lock"]) * 0.78)
			rigs[gol_char].hand_tells[other]["knuckle_blanch"] = maxf(float(rigs[gol_char].hand_tells[other]["knuckle_blanch"]), float(rigs[gol_char].hand_tells[gol_side]["knuckle_blanch"]) * 0.72)
		"smile_trap":
			rigs[gol_char].face_tells["fake_smile"] = strength * 0.78
		"decoy_body_distance":
			rigs[decoy_char].hand_tells[decoy_side]["closer_body"] = strength * 0.75
		"reverse_psych":
			pass # handled via bluff quote

static func _apply_gaze_misdirect(rigs: Array, gol_char: int, decoy_char: int, decoy_side: int, _strength: float) -> void:
	var r: Char3DRig = rigs[gol_char]
	if decoy_char == gol_char:
		r.face_tells["gaze_dart_active"] = true
		r.face_tells["gaze_dart_to"] = Vector2(-0.78 if decoy_side == 0 else 0.78, 0.85)
	else:
		r.face_tells["gaze_dart_active"] = true
		r.face_tells["gaze_dart_to"] = Vector2(-0.9 if decoy_char < gol_char else 0.9, 0.2)

static func apply_probe_reaction(rigs: Array, char_idx: int, side: int, is_real_gol: bool, difficulty: int) -> String:
	var r: Char3DRig = rigs[char_idx]
	r.hand_probed_flash[side] = 1.0
	if is_real_gol:
		# Involuntary micro-expression leak!
		var leak := 0.95 if difficulty == 0 else (0.76 if difficulty == 1 else 0.56)
		r.trigger_micro_expression({
			"eyebrow_flash": leak,
			"jaw_clench": leak * 0.85,
			"lip_pale": leak * 0.75,
			"throat_swallow": leak,
			"pupil_dilate": leak * 0.85,
			"blink_freeze": leak * 0.9,
			"head_defend": leak * 0.65,
		}, 1.15)
		r.show_speech(PROBE_LINES_GOL[randi() % PROBE_LINES_GOL.size()], 2.0)
		return "واکنش لحظه‌ای: نشانه‌های تنش/میکرو-اکسپرشن روی چهره!"
	else:
		# Relief micro-expression!
		r.trigger_micro_expression({
			"real_smile": 0.78 if difficulty < 2 else 0.35,
			"fake_smile": 0.0 if difficulty < 2 else 0.55,
			"head_tilt": 0.4,
		}, 1.0)
		r.show_speech(PROBE_LINES_EMPTY[randi() % PROBE_LINES_EMPTY.size()], 2.0)
		return "واکنش لحظه‌ای: آرامش و لبخند آسوده (یا بلوف استاد؟)"

static func get_hand_label_fa(rigs: Array, char_idx: int, side: int) -> String:
	var side_fa := "چپ" if side == 0 else "راست"
	return "دست %s %s" % [side_fa, rigs[char_idx].display_name]
