extends PanelContainer

signal closed

const RECIPES := [
	{
		"id": "garlic_butter_shrimp",
		"name": "蒜香黄油虾仁",
		"en": "Garlic Butter Shrimp",
		"ingredients": "大虾 8只 · 蒜末 15g · 黄油 10g · 黑胡椒与欧芹碎少许",
		"steps": [
			{"title": "步骤 1/4 · 备料腌制", "heat": "备料 · 约3分钟", "sec": 180, "desc": "大虾去壳开背去虾线，吸干水分，加少许盐和黑胡椒抓匀。", "pet": "霜汐狐趴在岛台边，眼睛直勾勾盯着新鲜大虾。"},
			{"title": "步骤 2/4 · 下虾仁大火快炒", "heat": "中大火 · 约2分钟", "sec": 120, "desc": "平底锅融化黄油，先爆香蒜末 15 秒，倒入虾仁大火翻炒至双面卷曲变红。", "pet": "暖灯小浣熊举高尾巴灯笼，帮你看清虾仁变色的火候！"},
			{"title": "步骤 3/4 · 淋柠檬汁收香", "heat": "中小火 · 约30秒", "sec": 30, "desc": "关小火挤入几滴柠檬汁，撒欧芹碎快速翻匀即可。", "pet": "香气飘满海景厨房，星澜幼鲸在窗边开心转圈。"},
			{"title": "步骤 4/4 · 装盘享用", "heat": "完成", "sec": 0, "desc": "趁热盛出装盘，搭配法棍或米饭都非常下饭！", "pet": "太棒了！现实里的你又学会了一道拿手菜。"}
		]
	},
	{
		"id": "tomato_egg_noodles",
		"name": "浓郁番茄滑蛋拌面",
		"en": "Creamy Tomato Egg Noodles",
		"ingredients": "番茄 2个 · 鸡蛋 2个 · 面条 100g · 生抽 1勺 · 番茄酱 1勺",
		"steps": [
			{"title": "步骤 1/3 · 炒出番茄浓汁", "heat": "中火 · 约3分钟", "sec": 180, "desc": "番茄去皮切丁，热油下锅加少许盐压炒出沙，放生抽和番茄酱炒匀。", "pet": "暖灯小浣熊提醒你：加一点盐能让番茄更快出汁哦。"},
			{"title": "步骤 2/3 · 滑蛋融合", "heat": "小火 · 约1分钟", "sec": 60, "desc": "转小火倒入打散的蛋液，凝固一半时轻轻推散，保留嫩滑口感。", "pet": "霜汐狐闻到酸甜香味，摇起了毛茸茸的大尾巴。"},
			{"title": "步骤 3/3 · 拌面出锅", "heat": "完成", "sec": 0, "desc": "煮好的面条过一下热水沥干，浇上番茄滑蛋撒葱花即可开动！", "pet": "热腾腾的一碗面完成啦，记得趁热吃。"}
		]
	},
	{
		"id": "teriyaki_chicken",
		"name": "照烧嫩煎鸡腿排",
		"en": "Teriyaki Pan-Seared Chicken",
		"ingredients": "去骨鸡腿 1块 · 生抽 2勺 · 料酒 1勺 · 蜂蜜 1勺 · 清水 3勺",
		"steps": [
			{"title": "步骤 1/3 · 鸡皮朝下慢煎", "heat": "中小火 · 约4分钟", "sec": 240, "desc": "鸡腿肉用牙签扎孔防缩，锅里不放油，鸡皮朝下中小火煎至金黄出油。", "pet": "滋滋作响的声音好治愈，三只宠物全都围过来了。"},
			{"title": "步骤 2/3 · 翻面淋照烧汁", "heat": "中小火 · 约3分钟", "sec": 180, "desc": "翻面煎 1 分钟后倒入调好的照烧汁，盖锅盖焖煮 2 分钟入味。", "pet": "暖灯小浣熊在旁边帮你盯紧锅盖，防止收汁太干。"},
			{"title": "步骤 3/3 · 大火收汁切块", "heat": "大火 · 约40秒", "sec": 40, "desc": "开盖大火把酱汁收浓至发亮，盛出切条撒白芝麻完成！", "pet": "金黄发亮的照烧鸡排大成功！"}
		]
	}
]

var _recipe_idx := 0
var _step_idx := 0
var _timer_left := 0.0
var _timer_running := false

var _title_label: Label
var _ing_label: Label
var _step_header: Label
var _step_desc: Label
var _pet_note: Label
var _timer_btn: Button

func _ready() -> void:
	_build_ui()
	_refresh()

func _build_ui() -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.11, 0.10, 0.09, 0.94)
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

	_title_label = Label.new()
	_title_label.add_theme_font_size_override("font_size", 32)
	_title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(_title_label)

	var close_btn := Button.new()
	close_btn.text = "返回"
	close_btn.custom_minimum_size = Vector2(140, 64)
	close_btn.pressed.connect(func(): closed.emit())
	header.add_child(close_btn)

	# 菜谱切换行
	var rec_row := HBoxContainer.new()
	rec_row.add_theme_constant_override("separation", 10)
	vbox.add_child(rec_row)
	for i in range(RECIPES.size()):
		var b := Button.new()
		b.text = RECIPES[i]["name"]
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(0, 64)
		b.pressed.connect(func(): _recipe_idx = i; _step_idx = 0; _timer_running = false; _refresh())
		rec_row.add_child(b)

	_ing_label = Label.new()
	_ing_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_ing_label.add_theme_font_size_override("font_size", 24)
	_ing_label.add_theme_color_override("font_color", Color(0.96, 0.84, 0.62))
	vbox.add_child(_ing_label)

	_step_header = Label.new()
	_step_header.add_theme_font_size_override("font_size", 30)
	vbox.add_child(_step_header)

	_step_desc = Label.new()
	_step_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_step_desc.add_theme_font_size_override("font_size", 26)
	vbox.add_child(_step_desc)

	_pet_note = Label.new()
	_pet_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_pet_note.add_theme_font_size_override("font_size", 24)
	_pet_note.add_theme_color_override("font_color", Color(0.68, 0.88, 0.96))
	vbox.add_child(_pet_note)

	var util_row := HBoxContainer.new()
	util_row.add_theme_constant_override("separation", 12)
	vbox.add_child(util_row)

	var speak_btn := Button.new()
	speak_btn.text = "语音播报本步"
	speak_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	speak_btn.custom_minimum_size = Vector2(0, 72)
	speak_btn.pressed.connect(_speak_current)
	util_row.add_child(speak_btn)

	_timer_btn = Button.new()
	_timer_btn.text = "开始计时"
	_timer_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_timer_btn.custom_minimum_size = Vector2(0, 72)
	_timer_btn.pressed.connect(_toggle_timer)
	util_row.add_child(_timer_btn)

	var nav_row := HBoxContainer.new()
	nav_row.add_theme_constant_override("separation", 14)
	vbox.add_child(nav_row)

	var prev_btn := Button.new()
	prev_btn.text = "上一步"
	prev_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	prev_btn.custom_minimum_size = Vector2(0, 76)
	prev_btn.pressed.connect(func():
		if _step_idx > 0:
			_step_idx -= 1
			_timer_running = false
			_refresh()
	)
	nav_row.add_child(prev_btn)

	var next_btn := Button.new()
	next_btn.text = "下一步 / 完成打卡"
	next_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	next_btn.custom_minimum_size = Vector2(0, 76)
	next_btn.pressed.connect(_next_step)
	nav_row.add_child(next_btn)

func _refresh() -> void:
	var rec: Dictionary = RECIPES[_recipe_idx]
	var steps: Array = rec["steps"]
	var st: Dictionary = steps[_step_idx]
	_title_label.text = "海景厨房 · %s (%s)" % [rec["name"], rec["en"]]
	_ing_label.text = "配料表：%s" % rec["ingredients"]
	_step_header.text = "%s  [%s]" % [st["title"], st["heat"]]
	_step_desc.text = str(st["desc"])
	_pet_note.text = "宠物互动：%s" % st["pet"]
	_timer_left = float(st["sec"])
	_update_timer_btn()

func _speak_current() -> void:
	var st: Dictionary = RECIPES[_recipe_idx]["steps"][_step_idx]
	GameState.speak_tts("%s。%s" % [st["title"], st["desc"]], "zh")

func _toggle_timer() -> void:
	if _timer_left <= 0:
		return
	_timer_running = not _timer_running
	_update_timer_btn()

func _next_step() -> void:
	var rec: Dictionary = RECIPES[_recipe_idx]
	var steps: Array = rec["steps"]
	if _step_idx < steps.size() - 1:
		_step_idx += 1
		_timer_running = false
		_refresh()
	else:
		GameState.complete_recipe(rec["id"])
		_pet_note.text = "已完成【%s】跟练打卡！宠物获得 +30 经验与 +25 贝壳！" % rec["name"]
		GameState.speak_tts("太棒了，这道菜完成啦！", "zh")

func _update_timer_btn() -> void:
	if _timer_left <= 0:
		_timer_btn.text = "本步无需计时"
	else:
		var mins := int(_timer_left) / 60
		var secs := int(_timer_left) % 60
		_timer_btn.text = ("%s %02d:%02d" % ["暂停" if _timer_running else "开始计时", mins, secs])

func _process(delta: float) -> void:
	if _timer_running and _timer_left > 0.0:
		_timer_left = max(0.0, _timer_left - delta)
		_update_timer_btn()
		if _timer_left <= 0.0:
			_timer_running = false
			GameState.speak_tts("时间到啦，可以进行下一步咯！", "zh")
