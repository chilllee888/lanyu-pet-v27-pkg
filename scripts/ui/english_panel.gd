extends PanelContainer

signal closed

const QUESTIONS := [
	{
		"id": "plant_orchid",
		"min_tier": 1,
		"cat": "植物英语",
		"prompt": "阳台上开得正艳的“蝴蝶兰”英文常用词是？",
		"speak": "My Phalaenopsis orchid is blooming by the window.",
		"answer": "orchid",
		"options": ["orchid", "cactus", "pine", "bamboo"],
		"explain": "orchid = 兰花，Phalaenopsis orchid = 蝴蝶兰。"
	},
	{
		"id": "plant_mist",
		"min_tier": 1,
		"cat": "养护动作",
		"prompt": "给鹿角蕨“喷水雾保湿”，最地道的动词是？",
		"speak": "Remember to mist the staghorn fern in dry weather.",
		"answer": "mist",
		"options": ["mist", "boil", "slice", "fold"],
		"explain": "mist 作动词表示“喷细雾”，养护鹿角蕨和兰花非常高频。"
	},
	{
		"id": "cook_simmer",
		"min_tier": 2,
		"cat": "厨房实用词",
		"prompt": "做饭步骤里“小火慢炖 10 分钟”最准确的动词是？",
		"speak": "Let the tomato sauce simmer for ten minutes.",
		"answer": "simmer",
		"options": ["simmer", "freeze", "rinse", "peel"],
		"explain": "simmer = 小火慢炖（略低于剧烈沸腾的状态）。"
	},
	{
		"id": "grammar_present_perfect",
		"min_tier": 2,
		"cat": "核心语法",
		"prompt": "补全句子：I ___ practiced ear training for three weeks.",
		"speak": "I have practiced ear training for three weeks.",
		"answer": "have",
		"options": ["have", "am", "was", "did"],
		"explain": "for + 一段时间表示从过去持续至今，用现在完成时 have + 过去分词。"
	},
	{
		"id": "dialogue_coffee",
		"min_tier": 1,
		"cat": "日常口语",
		"prompt": "在海边咖啡馆点单，最自然礼貌的表达是？",
		"speak": "Could I get an iced oat latte, please?",
		"answer": "Could I get an iced oat latte, please?",
		"options": [
			"Could I get an iced oat latte, please?",
			"Give me coffee now.",
			"I want buy coffee.",
			"Coffee is mine."
		],
		"explain": "Could I get ... please? 是日常点单最地道高频的礼貌句式。"
	},
	{
		"id": "grammar_subjunctive",
		"min_tier": 3,
		"cat": "进阶语法",
		"prompt": "虚拟语气：If I ___ you, I would check the orchid roots first.",
		"speak": "If I were you, I would check the orchid roots first.",
		"answer": "were",
		"options": ["were", "am", "will be", "have been"],
		"explain": "与现在事实相反的虚拟条件句，be 动词统一用 were。"
	}
]

var _current_q: Dictionary = {}
var _q_start_ms := 0
var _answered := false

var _stats_label: Label
var _prompt_label: Label
var _feedback_label: Label
var _options_box: VBoxContainer

func _ready() -> void:
	_build_ui()
	_next_question()

func _build_ui() -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.08, 0.12, 0.16, 0.94)
	style.set_corner_radius_all(24)
	style.set_content_margin_all(28)
	style.border_color = Color(1.0, 0.96, 0.88, 0.26)
	style.set_border_width_all(2)
	add_theme_stylebox_override("panel", style)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 16)
	add_child(vbox)

	var header := HBoxContainer.new()
	vbox.add_child(header)

	var title := Label.new()
	title.text = "英语角 · 零基础到流利自适应"
	title.add_theme_font_size_override("font_size", 32)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)

	var close_btn := Button.new()
	close_btn.text = "返回"
	close_btn.custom_minimum_size = Vector2(140, 64)
	close_btn.pressed.connect(func(): closed.emit())
	header.add_child(close_btn)

	_stats_label = Label.new()
	_stats_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_stats_label.add_theme_font_size_override("font_size", 24)
	_stats_label.add_theme_color_override("font_color", Color(0.65, 0.90, 0.85))
	vbox.add_child(_stats_label)

	var speak_btn := Button.new()
	speak_btn.text = "朗读例句 (原生英文语音)"
	speak_btn.custom_minimum_size = Vector2(0, 68)
	speak_btn.pressed.connect(func():
		if not _current_q.is_empty():
			GameState.speak_tts(_current_q["speak"], "en")
	)
	vbox.add_child(speak_btn)

	_prompt_label = Label.new()
	_prompt_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_prompt_label.add_theme_font_size_override("font_size", 28)
	vbox.add_child(_prompt_label)

	_options_box = VBoxContainer.new()
	_options_box.add_theme_constant_override("separation", 12)
	vbox.add_child(_options_box)

	_feedback_label = Label.new()
	_feedback_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_feedback_label.add_theme_font_size_override("font_size", 25)
	vbox.add_child(_feedback_label)

	var next_btn := Button.new()
	next_btn.text = "下一题"
	next_btn.custom_minimum_size = Vector2(0, 74)
	next_btn.pressed.connect(_next_question)
	vbox.add_child(next_btn)

func _next_question() -> void:
	_answered = false
	var tier := int(AdaptiveEngine.profile["english"]["tier"])
	var pool: Array = []
	for q in QUESTIONS:
		if int(q["min_tier"]) <= max(2, tier):
			pool.append(q)
	_current_q = AdaptiveEngine.pick_weighted_item("english", pool)
	_q_start_ms = Time.get_ticks_msec()

	_prompt_label.text = "[%s] %s" % [_current_q["cat"], _current_q["prompt"]]
	_feedback_label.text = "选出最准确的答案，答完自动朗读地道例句。"
	_feedback_label.add_theme_color_override("font_color", Color(0.85, 0.88, 0.92))

	for c in _options_box.get_children():
		c.queue_free()

	var opts: Array = _current_q["options"].duplicate()
	opts.shuffle()
	for opt in opts:
		var btn := Button.new()
		btn.text = str(opt)
		btn.custom_minimum_size = Vector2(0, 76)
		btn.add_theme_font_size_override("font_size", 26)
		btn.pressed.connect(_on_answer.bind(str(opt)))
		_options_box.add_child(btn)

	_refresh_stats()

func _on_answer(chosen: String) -> void:
	if _answered:
		return
	_answered = true
	var elapsed := Time.get_ticks_msec() - _q_start_ms
	var ok := chosen == str(_current_q["answer"])
	AdaptiveEngine.record_attempt("english", _current_q["id"], ok, elapsed, chosen)

	if ok:
		GameState.reward_activity(16, 2, 10)
		_feedback_label.text = "正确！%s (+16 经验)" % _current_q["explain"]
		_feedback_label.add_theme_color_override("font_color", Color(0.45, 0.92, 0.62))
	else:
		_feedback_label.text = "解析：%s（已加入弱点专项复习）" % _current_q["explain"]
		_feedback_label.add_theme_color_override("font_color", Color(0.98, 0.55, 0.50))

	GameState.speak_tts(_current_q["speak"], "en")
	_refresh_stats()

func _refresh_stats() -> void:
	var labels := {}
	for q in QUESTIONS:
		labels[q["id"]] = q["cat"]
	_stats_label.text = AdaptiveEngine.get_weakness_summary("english", labels)
