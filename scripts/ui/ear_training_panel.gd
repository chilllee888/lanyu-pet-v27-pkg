extends PanelContainer

signal closed

const TEX_FOX := preload("res://assets/pet_frost_fox.png")
const TEX_WHALE := preload("res://assets/pet_celestial_whale.png")
const TEX_RACCOON := preload("res://assets/pet_lantern_raccoon.png")

const PITCH_CHOICES := [
	{"id": "higher", "name": "第二个音更高 ↑"},
	{"id": "lower", "name": "第二个音更低 ↓"},
	{"id": "same", "name": "两个音一样高 ="}
]

const SOLFEGE := [
	{"id": "do", "name": "Do (1)", "semi": 0},
	{"id": "re", "name": "Re (2)", "semi": 2},
	{"id": "mi", "name": "Mi (3)", "semi": 4},
	{"id": "sol", "name": "Sol (5)", "semi": 7}
]

const INTERVALS := [
	{"id": "M2", "name": "大二度", "semi": 2, "min_tier": 1},
	{"id": "m3", "name": "小三度", "semi": 3, "min_tier": 1},
	{"id": "M3", "name": "大三度", "semi": 4, "min_tier": 1},
	{"id": "P4", "name": "纯四度", "semi": 5, "min_tier": 1},
	{"id": "P5", "name": "纯五度", "semi": 7, "min_tier": 1},
	{"id": "M6", "name": "大六度", "semi": 9, "min_tier": 2},
	{"id": "P8", "name": "纯八度", "semi": 12, "min_tier": 1}
]

const CHORDS := [
	{"id": "maj", "name": "大三和弦", "offs": [0, 4, 7], "min_tier": 1},
	{"id": "min", "name": "小三和弦", "offs": [0, 3, 7], "min_tier": 1},
	{"id": "dim", "name": "减三和弦", "offs": [0, 3, 6], "min_tier": 2},
	{"id": "dom7", "name": "属七和弦", "offs": [0, 4, 7, 10], "min_tier": 2}
]

const PRAISE_LINES := [
	"太棒了！拉礼花为你庆祝！",
	"哇塞，你的耳朵也太灵了吧！",
	"答对啦！给你撒一把幸运彩带！",
	"完全正确！我为你鼓掌加油！",
	"好厉害！照这个进度很快就是绝对音感啦！"
]

const MODES := ["pitch", "solfege", "interval", "chord"]
const MODE_NAMES := {
	"pitch": "入门·音高高低分辨",
	"solfege": "基础·单音唱名(Do Re Mi Sol)",
	"interval": "进阶·音程辨识",
	"chord": "高阶·和弦性质"
}

var _mode_idx := 0 # 默认从最友好的“音高高低分辨”开始！
var _current_q: Dictionary = {}
var _note_a := 60
var _note_b := 64
var _q_start_ms := 0
var _answered := false

var _stats_label: Label
var _prompt_label: Label
var _feedback_label: Label
var _options_grid: GridContainer
var _mode_btn: Button
var _pet_sprite: TextureRect
var _confetti_layer: Control
var _pet_bounce := 0.0
var _confetti_particles: Array = []

func _ready() -> void:
	_build_ui()
	_next_question()

func _get_active_pet_tex() -> Texture2D:
	var pid: String = GameState.data["player"]["active_pet_id"]
	if pid == "celestial_whale":
		return TEX_WHALE
	elif pid == "lantern_raccoon":
		return TEX_RACCOON
	return TEX_FOX

func _build_ui() -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.08, 0.11, 0.17, 0.94)
	style.set_corner_radius_all(24)
	style.set_content_margin_all(26)
	style.border_color = Color(1.0, 0.96, 0.88, 0.28)
	style.set_border_width_all(2)
	add_theme_stylebox_override("panel", style)

	var root_box := Control.new()
	root_box.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(root_box)

	var vbox := VBoxContainer.new()
	vbox.set_anchors_preset(Control.PRESET_FULL_RECT)
	vbox.add_theme_constant_override("separation", 14)
	root_box.add_child(vbox)

	# 顶栏
	var header := HBoxContainer.new()
	vbox.add_child(header)

	var title := Label.new()
	title.text = "音乐房 · 视唱练耳 (循序渐进)"
	title.add_theme_font_size_override("font_size", 32)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)

	var close_btn := Button.new()
	close_btn.text = "返回"
	close_btn.custom_minimum_size = Vector2(140, 64)
	close_btn.pressed.connect(func(): AudioSynth.stop_all(); closed.emit())
	header.add_child(close_btn)

	# 宠物陪伴 + 反馈互动区
	var pet_stage := HBoxContainer.new()
	pet_stage.add_theme_constant_override("separation", 16)
	pet_stage.custom_minimum_size = Vector2(0, 175)
	vbox.add_child(pet_stage)

	_pet_sprite = TextureRect.new()
	_pet_sprite.texture = _get_active_pet_tex()
	_pet_sprite.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_pet_sprite.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_pet_sprite.custom_minimum_size = Vector2(170, 170)
	_pet_sprite.pivot_offset = Vector2(85, 140)
	pet_stage.add_child(_pet_sprite)

	var right_info := VBoxContainer.new()
	right_info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_info.alignment = BoxContainer.ALIGNMENT_CENTER
	right_info.add_theme_constant_override("separation", 8)
	pet_stage.add_child(right_info)

	_stats_label = Label.new()
	_stats_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_stats_label.add_theme_font_size_override("font_size", 22)
	_stats_label.add_theme_color_override("font_color", Color(0.62, 0.86, 0.98))
	right_info.add_child(_stats_label)

	_feedback_label = Label.new()
	_feedback_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_feedback_label.add_theme_font_size_override("font_size", 25)
	right_info.add_child(_feedback_label)

	# 难度模式切换 + 重听
	var ctrl_row := HBoxContainer.new()
	ctrl_row.add_theme_constant_override("separation", 12)
	vbox.add_child(ctrl_row)

	_mode_btn = Button.new()
	_mode_btn.text = "当前：入门·音高高低分辨 (点此换阶)"
	_mode_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_mode_btn.custom_minimum_size = Vector2(0, 72)
	_mode_btn.pressed.connect(_cycle_mode)
	ctrl_row.add_child(_mode_btn)

	var replay_btn := Button.new()
	replay_btn.text = "重听钢琴"
	replay_btn.custom_minimum_size = Vector2(200, 72)
	replay_btn.pressed.connect(_play_current_audio)
	ctrl_row.add_child(replay_btn)

	_prompt_label = Label.new()
	_prompt_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_prompt_label.add_theme_font_size_override("font_size", 28)
	vbox.add_child(_prompt_label)

	_options_grid = GridContainer.new()
	_options_grid.columns = 2
	_options_grid.add_theme_constant_override("h_separation", 14)
	_options_grid.add_theme_constant_override("v_separation", 14)
	vbox.add_child(_options_grid)

	# 迷你参考钢琴键
	var kb_row := HBoxContainer.new()
	kb_row.add_theme_constant_override("separation", 4)
	vbox.add_child(kb_row)
	for wn in [
		{"n": "Do", "m": 60}, {"n": "Re", "m": 62}, {"n": "Mi", "m": 64}, {"n": "Fa", "m": 65},
		{"n": "Sol", "m": 67}, {"n": "La", "m": 69}, {"n": "Si", "m": 71}, {"n": "Do↑", "m": 72}
	]:
		var kbtn := Button.new()
		kbtn.text = wn["n"]
		kbtn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		kbtn.custom_minimum_size = Vector2(0, 64)
		kbtn.pressed.connect(func(): AudioSynth.play_note(int(wn["m"]), 0.45))
		kb_row.add_child(kbtn)

	var next_btn := Button.new()
	next_btn.text = "下一题"
	next_btn.custom_minimum_size = Vector2(0, 74)
	next_btn.pressed.connect(_next_question)
	vbox.add_child(next_btn)

	# 礼花粒子绘制层（不拦截点击）
	_confetti_layer = Control.new()
	_confetti_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	_confetti_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_confetti_layer.draw.connect(_draw_confetti)
	root_box.add_child(_confetti_layer)

func _cycle_mode() -> void:
	_mode_idx = (_mode_idx + 1) % MODES.size()
	var m: String = MODES[_mode_idx]
	_mode_btn.text = "当前：%s (点此换阶)" % MODE_NAMES[m]
	_next_question()

func _next_question() -> void:
	_answered = false
	_pet_sprite.texture = _get_active_pet_tex()
	var pet := GameState.get_active_pet()
	_feedback_label.text = "%s 正竖起耳朵陪你一起听..." % pet["name"]
	_feedback_label.add_theme_color_override("font_color", Color(0.88, 0.90, 0.94))
	_q_start_ms = Time.get_ticks_msec()

	var m: String = MODES[_mode_idx]
	var choices: Array = []

	if m == "pitch":
		# 循序渐进：先从跨度大的音高分辨开始，随着正确率提高缩小音高差
		var tier := int(AdaptiveEngine.profile["ear_training"]["tier"])
		var max_gap := 9 if tier <= 1 else (5 if tier == 2 else 3)
		var min_gap := 4 if tier <= 1 else (2 if tier == 2 else 1)
		_note_a = randi_range(58, 66)
		var kind := randi() % 3
		if kind == 0:
			_note_b = _note_a + randi_range(min_gap, max_gap)
			_current_q = PITCH_CHOICES[0]
		elif kind == 1:
			_note_b = _note_a - randi_range(min_gap, max_gap)
			_current_q = PITCH_CHOICES[1]
		else:
			_note_b = _note_a
			_current_q = PITCH_CHOICES[2]
		_prompt_label.text = "先听两个钢琴音，判断第二个音比第一个音："
		choices = PITCH_CHOICES.duplicate()
		_options_grid.columns = 1
	elif m == "solfege":
		_note_a = 60 # 先播标准 Do 作为参考音
		_current_q = AdaptiveEngine.pick_weighted_item("ear_training", SOLFEGE)
		_note_b = 60 + int(_current_q["semi"])
		_prompt_label.text = "先听参考音 Do，再听第二个音，它是什么唱名？"
		choices = SOLFEGE.duplicate()
		_options_grid.columns = 2
	elif m == "interval":
		_note_a = randi_range(57, 65)
		_current_q = AdaptiveEngine.pick_weighted_item("ear_training", INTERVALS)
		_note_b = _note_a + int(_current_q["semi"])
		_prompt_label.text = "听辨这两个音之间的音程："
		choices = _pick_four_choices(INTERVALS, _current_q)
		_options_grid.columns = 2
	else:
		_note_a = randi_range(57, 65)
		_current_q = AdaptiveEngine.pick_weighted_item("ear_training", CHORDS)
		_prompt_label.text = "听辨以下和弦的性质："
		choices = CHORDS.duplicate()
		_options_grid.columns = 2

	for c in _options_grid.get_children():
		c.queue_free()

	for ch in choices:
		var btn := Button.new()
		btn.text = ch["name"]
		btn.custom_minimum_size = Vector2(0, 78)
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.add_theme_font_size_override("font_size", 27)
		btn.pressed.connect(_on_answer.bind(ch))
		_options_grid.add_child(btn)

	_refresh_stats()
	_play_current_audio()

func _pick_four_choices(pool: Array, target: Dictionary) -> Array:
	var res: Array = [target]
	var sh := pool.duplicate()
	sh.shuffle()
	for it in sh:
		if res.size() >= 4:
			break
		if it["id"] != target["id"]:
			res.append(it)
	res.shuffle()
	return res

func _play_current_audio() -> void:
	var m: String = MODES[_mode_idx]
	if m == "chord":
		AudioSynth.play_chord(_note_a, _current_q["offs"], true)
	else:
		AudioSynth.play_interval(_note_a, _note_b - _note_a, false)

func _on_answer(chosen: Dictionary) -> void:
	if _answered:
		return
	_answered = true
	var elapsed := Time.get_ticks_msec() - _q_start_ms
	var ok: bool = chosen["id"] == _current_q["id"]
	AdaptiveEngine.record_attempt("ear_training", _current_q["id"], ok, elapsed, chosen["id"])

	var pet := GameState.get_active_pet()
	if ok:
		GameState.reward_activity(18, 2, 12)
		var praise := str(PRAISE_LINES[randi() % PRAISE_LINES.size()])
		_feedback_label.text = "🎉 【%s】：%s (+18经验)" % [pet["name"], praise]
		_feedback_label.add_theme_color_override("font_color", Color(0.48, 0.95, 0.65))
		_trigger_pet_celebration(praise)
	else:
		_feedback_label.text = "没关系！正确答案是【%s】，再多听一遍记住它的感觉~" % _current_q["name"]
		_feedback_label.add_theme_color_override("font_color", Color(0.98, 0.62, 0.52))
	_refresh_stats()

func _trigger_pet_celebration(praise_text: String) -> void:
	_pet_bounce = 0.65
	GameState.speak_tts(praise_text, "zh")
	# 在宠物周围拉礼花（32枚彩色礼花粒子爆发）
	var origin := Vector2(180, 180)
	var colors := [
		Color(1.0, 0.82, 0.28), Color(0.98, 0.45, 0.58),
		Color(0.38, 0.86, 0.98), Color(0.55, 0.94, 0.58), Color(0.85, 0.62, 1.0)
	]
	for _i in range(32):
		var ang := randf_range(-PI * 0.95, -PI * 0.05)
		var spd := randf_range(220.0, 560.0)
		_confetti_particles.append({
			"pos": origin,
			"vel": Vector2(cos(ang) * spd, sin(ang) * spd - 80.0),
			"color": colors[randi() % colors.size()],
			"size": randf_range(7.0, 14.0),
			"life": randf_range(0.8, 1.35)
		})

func _draw_confetti() -> void:
	for p in _confetti_particles:
		var col: Color = p["color"]
		col.a = clamp(float(p["life"]), 0.0, 1.0)
		_confetti_layer.draw_rect(Rect2(p["pos"], Vector2(p["size"], p["size"] * 0.65)), col)

func _process(delta: float) -> void:
	if _pet_bounce > 0.0:
		_pet_bounce = max(0.0, _pet_bounce - delta)
		var s := 1.0 + sin((_pet_bounce / 0.65) * PI * 2.0) * 0.14
		_pet_sprite.scale = Vector2(s, s)
	else:
		_pet_sprite.scale = Vector2.ONE

	if _confetti_particles.size() > 0:
		for i in range(_confetti_particles.size() - 1, -1, -1):
			var p: Dictionary = _confetti_particles[i]
			p["vel"] = Vector2(p["vel"].x * 0.98, p["vel"].y + 680.0 * delta)
			p["pos"] = p["pos"] + p["vel"] * delta
			p["life"] = float(p["life"]) - delta
			if float(p["life"]) <= 0.0:
				_confetti_particles.remove_at(i)
		_confetti_layer.queue_redraw()

func _refresh_stats() -> void:
	var labels := {"higher": "高音辨识", "lower": "低音辨识", "same": "同音辨识"}
	for arr in [SOLFEGE, INTERVALS, CHORDS]:
		for it in arr:
			labels[it["id"]] = it["name"]
	_stats_label.text = AdaptiveEngine.get_weakness_summary("ear_training", labels)
