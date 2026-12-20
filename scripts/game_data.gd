extends Node

## Autoload managing all 100 tips (50 Gol-giri + 50 Ostad), saved stats, settings, and progress (100% offline).

const GOLGIRI_PATH := "res://data/golgiri_tips.json"
const OSTAD_PATH := "res://data/ostad_tips.json"
const SAVE_PATH := "user://golgir_save.json"

var golgiri_tips: Array = []
var ostad_tips: Array = []
var tip_by_clue_key: Dictionary = {}
var tip_by_trick_key: Dictionary = {}

# Persistent player data
var learned_golgiri: Array = []
var learned_ostad: Array = []
var total_rounds: int = 0
var total_wins: int = 0
var total_direct_hits: int = 0 # تک‌ضرب
var current_streak: int = 0
var best_streak: int = 0
var high_score: int = 0
var category_stats: Dictionary = {} # category -> {seen, correct}
var sound_enabled: bool = true
var difficulty: int = 1 # 0=مبتدی, 1=حرفه‌ای, 2=استاد بزرگ
var mode: int = 0 # 0=آموزشی (با راهنما), 1=چالش حرفه‌ای (بدون راهنما), 2=آزمون ویژه دست‌خوانی

var active_tutorial_tab: int = 0 # 0=golgiri, 1=ostad

func _ready() -> void:
	_load_tips()
	_load_save()

func _load_tips() -> void:
	golgiri_tips = _read_json_array(GOLGIRI_PATH)
	ostad_tips = _read_json_array(OSTAD_PATH)
	tip_by_clue_key.clear()
	for t in golgiri_tips:
		if t.has("clue_key"):
			tip_by_clue_key[t["clue_key"]] = t
	tip_by_trick_key.clear()
	for t in ostad_tips:
		if t.has("trick_key"):
			tip_by_trick_key[t["trick_key"]] = t

func _read_json_array(path: String) -> Array:
	if not FileAccess.file_exists(path):
		push_warning("Missing JSON file: " + path)
		return []
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return []
	var txt := f.get_as_text()
	f.close()
	var parsed = JSON.parse_string(txt)
	if typeof(parsed) == TYPE_ARRAY:
		return parsed
	return []

func _load_save() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f == null:
		return
	var data = JSON.parse_string(f.get_as_text())
	f.close()
	if typeof(data) != TYPE_DICTIONARY:
		return
	learned_golgiri = data.get("learned_golgiri", [])
	learned_ostad = data.get("learned_ostad", [])
	total_rounds = int(data.get("total_rounds", 0))
	total_wins = int(data.get("total_wins", 0))
	total_direct_hits = int(data.get("total_direct_hits", 0))
	current_streak = int(data.get("current_streak", 0))
	best_streak = int(data.get("best_streak", 0))
	high_score = int(data.get("high_score", 0))
	category_stats = data.get("category_stats", {})
	sound_enabled = bool(data.get("sound_enabled", true))
	difficulty = int(data.get("difficulty", 1))
	mode = int(data.get("mode", 0))

func save_progress() -> void:
	var data := {
		"learned_golgiri": learned_golgiri,
		"learned_ostad": learned_ostad,
		"total_rounds": total_rounds,
		"total_wins": total_wins,
		"total_direct_hits": total_direct_hits,
		"current_streak": current_streak,
		"best_streak": best_streak,
		"high_score": high_score,
		"category_stats": category_stats,
		"sound_enabled": sound_enabled,
		"difficulty": difficulty,
		"mode": mode,
	}
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(data, "\t"))
		f.close()

func toggle_learned(is_ostad: bool, tip_id: int) -> bool:
	var arr: Array = learned_ostad if is_ostad else learned_golgiri
	var idx := arr.find(tip_id)
	var now_learned := false
	if idx >= 0:
		arr.remove_at(idx)
	else:
		arr.append(tip_id)
		now_learned = true
	save_progress()
	return now_learned

func is_learned(is_ostad: bool, tip_id: int) -> bool:
	var arr: Array = learned_ostad if is_ostad else learned_golgiri
	return arr.has(tip_id)

func record_round_result(won: bool, direct_hit: bool, score: int, clues_used: Array) -> void:
	total_rounds += 1
	if won:
		total_wins += 1
		current_streak += 1
		if current_streak > best_streak:
			best_streak = current_streak
		if direct_hit:
			total_direct_hits += 1
	else:
		current_streak = 0
	if score > high_score:
		high_score = score
	for clue_key in clues_used:
		if tip_by_clue_key.has(clue_key):
			var cat: String = tip_by_clue_key[clue_key]["category"]
			if not category_stats.has(cat):
				category_stats[cat] = {"seen": 0, "correct": 0}
			category_stats[cat]["seen"] = int(category_stats[cat]["seen"]) + 1
			if won:
				category_stats[cat]["correct"] = int(category_stats[cat]["correct"]) + 1
	save_progress()

func get_rank_title() -> String:
	var pct := 0.0
	if total_rounds > 0:
		pct = float(total_wins) / float(total_rounds)
	if total_rounds < 3:
		return "نوآموز قهوه‌خانه"
	elif pct >= 0.80 and total_rounds >= 10:
		return "استاد اعظم گل‌گیری"
	elif pct >= 0.65:
		return "چشمِ تیزبین"
	elif pct >= 0.45:
		return "گل‌گیرِ خوش‌فکر"
	else:
		return "کارآموز ریزبینی"

func to_persian_digits(val) -> String:
	var s := str(val)
	var eng := ["0","1","2","3","4","5","6","7","8","9"]
	var fa := ["۰","۱","۲","۳","۴","۵","۶","۷","۸","۹"]
	for i in range(10):
		s = s.replace(eng[i], fa[i])
	return s
