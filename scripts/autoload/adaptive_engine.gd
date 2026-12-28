extends Node

const STATS_PATH := "user://lanyu_adaptive_stats_v2.json"

var profile: Dictionary = {
	"ear_training": {
		"tier": 1,
		"streak": 0,
		"total_answered": 0,
		"total_correct": 0,
		"skills": {}
	},
	"english": {
		"tier": 1,
		"streak": 0,
		"total_answered": 0,
		"total_correct": 0,
		"skills": {}
	}
}

func _ready() -> void:
	load_profile()

func save_profile() -> void:
	var f := FileAccess.open(STATS_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(profile, "\t"))
		f.close()

func load_profile() -> void:
	if not FileAccess.file_exists(STATS_PATH):
		return
	var f := FileAccess.open(STATS_PATH, FileAccess.READ)
	if not f:
		return
	var parsed = JSON.parse_string(f.get_as_text())
	f.close()
	if typeof(parsed) == TYPE_DICTIONARY:
		for domain in ["ear_training", "english"]:
			if parsed.has(domain):
				profile[domain] = parsed[domain]

func record_attempt(domain: String, skill_id: String, is_correct: bool, response_ms: int, chosen_id: String = "") -> void:
	if not profile.has(domain):
		return
	var d: Dictionary = profile[domain]
	d["total_answered"] = int(d["total_answered"]) + 1
	if is_correct:
		d["total_correct"] = int(d["total_correct"]) + 1
		d["streak"] = int(d["streak"]) + 1
	else:
		d["streak"] = 0

	var skills: Dictionary = d["skills"]
	if not skills.has(skill_id):
		skills[skill_id] = {
			"attempts": 0,
			"correct": 0,
			"avg_ms": float(response_ms),
			"weight": 1.0,
			"confusions": {}
		}

	var s: Dictionary = skills[skill_id]
	s["attempts"] = int(s["attempts"]) + 1
	if is_correct:
		s["correct"] = int(s["correct"]) + 1
		var speed_factor := 0.85 if response_ms < 4500 else 0.94
		s["weight"] = max(0.25, float(s["weight"]) * speed_factor)
	else:
		s["weight"] = min(5.0, float(s["weight"]) * 1.65 + 0.4)
		if chosen_id != "" and chosen_id != skill_id:
			var conf: Dictionary = s["confusions"]
			conf[chosen_id] = int(conf.get(chosen_id, 0)) + 1

	s["avg_ms"] = (float(s["avg_ms"]) * (int(s["attempts"]) - 1) + float(response_ms)) / float(s["attempts"])

	if int(d["streak"]) >= 5 and int(d["tier"]) < 5:
		d["tier"] = int(d["tier"]) + 1
		d["streak"] = 0
	elif not is_correct and int(d["total_answered"]) >= 6:
		var acc := float(d["total_correct"]) / float(d["total_answered"])
		if acc < 0.52 and int(d["tier"]) > 1:
			d["tier"] = int(d["tier"]) - 1

	save_profile()

func pick_weighted_item(domain: String, candidates: Array) -> Dictionary:
	var skills: Dictionary = profile[domain]["skills"]
	var total_weight := 0.0
	var weights: Array[float] = []
	for item in candidates:
		var sid: String = item["id"]
		var w := 1.2
		if skills.has(sid):
			w = float(skills[sid]["weight"])
		weights.append(w)
		total_weight += w

	var r := randf() * total_weight
	var acc := 0.0
	for i in range(candidates.size()):
		acc += weights[i]
		if r <= acc:
			return candidates[i]
	return candidates[0]

func get_weakness_summary(domain: String, label_map: Dictionary) -> String:
	var d: Dictionary = profile[domain]
	var total := int(d["total_answered"])
	if total == 0:
		return "自适应模式就绪：答题后将自动追踪你的长期弱点。"
	var acc := int(round(100.0 * float(d["total_correct"]) / float(total)))
	var tier_names := ["入门", "初级", "中级", "高级", "专业"]
	var t_name: String = tier_names[clamp(int(d["tier"]) - 1, 0, 4)]

	var skills: Dictionary = d["skills"]
	var worst_id := ""
	var worst_weight := 0.0
	for sid in skills.keys():
		var w := float(skills[sid]["weight"])
		if w > worst_weight:
			worst_weight = w
			worst_id = sid

	var weak_str := "掌握均衡"
	if worst_id != "" and worst_weight > 1.3:
		weak_str = "当前弱点：%s" % label_map.get(worst_id, worst_id)

	return "自适应·%s | 正确率 %d%% (%d题) | %s" % [t_name, acc, total, weak_str]
