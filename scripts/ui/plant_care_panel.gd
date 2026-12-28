extends PanelContainer

signal closed

var _selected_idx := 0
var _plant_title: Label
var _plant_meta: Label
var _plant_status: Label
var _plant_tip: Label
var _feedback_label: Label
var _tabs_row: HBoxContainer

func _ready() -> void:
	_build_ui()
	_refresh_view()

func _build_ui() -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.09, 0.13, 0.11, 0.94)
	style.set_corner_radius_all(24)
	style.set_content_margin_all(28)
	style.border_color = Color(1.0, 0.96, 0.88, 0.26)
	style.set_border_width_all(2)
	add_theme_stylebox_override("panel", style)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 18)
	add_child(vbox)

	var header := HBoxContainer.new()
	vbox.add_child(header)

	var title := Label.new()
	title.text = "阳光植物角 · 真实养护与花房"
	title.add_theme_font_size_override("font_size", 32)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)

	var close_btn := Button.new()
	close_btn.text = "返回"
	close_btn.custom_minimum_size = Vector2(140, 64)
	close_btn.pressed.connect(func(): closed.emit())
	header.add_child(close_btn)

	_tabs_row = HBoxContainer.new()
	_tabs_row.add_theme_constant_override("separation", 10)
	vbox.add_child(_tabs_row)

	var plants: Array = GameState.data["plants"]
	for i in range(plants.size()):
		var btn := Button.new()
		btn.text = str(plants[i]["name"]).split(" · ")[0]
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.custom_minimum_size = Vector2(0, 68)
		btn.pressed.connect(_select_plant.bind(i))
		_tabs_row.add_child(btn)

	_plant_title = Label.new()
	_plant_title.add_theme_font_size_override("font_size", 30)
	vbox.add_child(_plant_title)

	_plant_meta = Label.new()
	_plant_meta.add_theme_font_size_override("font_size", 24)
	_plant_meta.add_theme_color_override("font_color", Color(0.72, 0.92, 0.78))
	vbox.add_child(_plant_meta)

	_plant_status = Label.new()
	_plant_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_plant_status.add_theme_font_size_override("font_size", 26)
	vbox.add_child(_plant_status)

	_plant_tip = Label.new()
	_plant_tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_plant_tip.add_theme_font_size_override("font_size", 23)
	_plant_tip.add_theme_color_override("font_color", Color(0.95, 0.88, 0.68))
	vbox.add_child(_plant_tip)

	var actions := GridContainer.new()
	actions.columns = 2
	actions.add_theme_constant_override("h_separation", 14)
	actions.add_theme_constant_override("v_separation", 14)
	vbox.add_child(actions)

	_add_btn(actions, "浸盆 / 浇水", func(): _do_care("water"))
	_add_btn(actions, "黄铜壶喷雾保湿", func(): _do_care("mist"))
	_add_btn(actions, "宠物协同养护", func(): _do_care("pet_help"))
	_add_btn(actions, "朗读英文学名", func():
		var p: Dictionary = GameState.data["plants"][_selected_idx]
		GameState.speak_tts(str(p["en"]), "en")
	)

	_feedback_label = Label.new()
	_feedback_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_feedback_label.add_theme_font_size_override("font_size", 25)
	_feedback_label.text = "点击上方操作照顾植物，三只宠物也会参与互动哦。"
	vbox.add_child(_feedback_label)

func _add_btn(parent: Node, txt: String, cb: Callable) -> void:
	var b := Button.new()
	b.text = txt
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.custom_minimum_size = Vector2(0, 78)
	b.pressed.connect(cb)
	parent.add_child(b)

func _select_plant(idx: int) -> void:
	_selected_idx = idx
	_refresh_view()

func _do_care(action: String) -> void:
	var p: Dictionary = GameState.data["plants"][_selected_idx]
	var pet := GameState.get_active_pet()
	match action:
		"water":
			if int(p["moisture"]) >= 88:
				_feedback_label.text = "基质还很湿润呢，再浇容易闷根，先通风晾一晾吧。"
				return
			p["moisture"] = min(100, int(p["moisture"]) + 24)
			p["growth"] = min(100, int(p["growth"]) + 8)
			GameState.reward_activity(12, 1, 8)
			_feedback_label.text = "浇水完成！%s 的根系慢慢变成饱满的翠绿色 (+12 经验)。" % p["name"]
		"mist":
			p["humidity"] = min(100, int(p["humidity"]) + 18)
			p["growth"] = min(100, int(p["growth"]) + 6)
			GameState.reward_activity(10, 1, 6)
			_feedback_label.text = "细密水雾落在叶片上，空气湿度提升到了 %d%%！" % int(p["humidity"])
		"pet_help":
			p["humidity"] = min(100, int(p["humidity"]) + 12)
			p["growth"] = min(100, int(p["growth"]) + 12)
			GameState.reward_activity(16, 3, 10)
			var msg := "%s 帮忙照料了 %s，长势明显变好啦！(+16 经验)" % [pet["name"], p["name"]]
			_feedback_label.text = msg
			GameState.speak_tts(msg, "zh")
	GameState.save_game()
	_refresh_view()

func _refresh_view() -> void:
	var p: Dictionary = GameState.data["plants"][_selected_idx]
	var stages: Array = p["stage_names"]
	var g := int(p["growth"])
	var stage_idx := 0 if g < 40 else (1 if g < 80 else 2)
	var root_hint := "翠绿饱水" if int(p["moisture"]) >= 50 else "银白偏干（建议补水）"

	_plant_title.text = str(p["name"])
	_plant_meta.text = "英文名：%s  |  栽培方式：%s" % [p["en"], p["mount"]]
	_plant_status.text = "当前阶段：%s (%d%%)\n基质水分：%d%%（状态：%s）  |  环境湿度：%d%%" % [
		stages[stage_idx], g, int(p["moisture"]), root_hint, int(p["humidity"])
	]
	_plant_tip.text = "养护小贴士：%s" % p["tip"]
