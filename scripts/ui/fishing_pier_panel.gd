extends PanelContainer

signal closed

const Catalog := preload("res://scripts/data/fish_catalog.gd")

var _period: Dictionary = {}
var _sea_canvas: Control
var _time_label: Label
var _status_label: Label
var _cast_btn: Button
var _bar: ProgressBar
var _decision_box: HBoxContainer
var _donate_btn: Button
var _sell_btn: Button

# 海中可见鱼影（仿动森：抛竿前就能看到海里的鱼影大小和有没有鲨鱼背鳍！）
var _shadows: Array = []
var _target_species: Dictionary = {}
var _pending_catch: Dictionary = {}

var _state := "idle" # "idle" | "waiting" | "biting" | "caught"
var _wait_timer := 0.0
var _cursor := 0.0
var _dir := 1.0
var _time_acc := 0.0

func _ready() -> void:
	_period = Catalog.get_current_period()
	_build_ui()
	_spawn_sea_shadows()

func _build_ui() -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.06, 0.13, 0.20, 0.95)
	style.set_corner_radius_all(24)
	style.set_content_margin_all(24)
	style.border_color = Color(0.75, 0.92, 1.0, 0.28)
	style.set_border_width_all(2)
	add_theme_stylebox_override("panel", style)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 14)
	add_child(vbox)

	var header := HBoxContainer.new()
	vbox.add_child(header)

	var title := Label.new()
	title.text = "海边阳光钓鱼码头"
	title.add_theme_font_size_override("font_size", 32)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)

	var close_btn := Button.new()
	close_btn.text = "离开码头"
	close_btn.custom_minimum_size = Vector2(160, 62)
	close_btn.pressed.connect(func(): closed.emit())
	header.add_child(close_btn)

	_time_label = Label.new()
	_time_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_time_label.add_theme_font_size_override("font_size", 23)
	_time_label.add_theme_color_override("font_color", Color(0.98, 0.88, 0.62))
	vbox.add_child(_time_label)

	_sea_canvas = Control.new()
	_sea_canvas.custom_minimum_size = Vector2(0, 500)
	_sea_canvas.clip_contents = true
	_sea_canvas.draw.connect(_draw_sea)
	vbox.add_child(_sea_canvas)

	_bar = ProgressBar.new()
	_bar.min_value = 0
	_bar.max_value = 100
	_bar.custom_minimum_size = Vector2(0, 42)
	vbox.add_child(_bar)

	_cast_btn = Button.new()
	_cast_btn.text = "向海面抛竿"
	_cast_btn.custom_minimum_size = Vector2(0, 82)
	_cast_btn.pressed.connect(_on_cast_btn)
	vbox.add_child(_cast_btn)

	# 钓到鱼后的动森式二选一按钮（放进海洋馆 / 卖掉换贝壳）
	_decision_box = HBoxContainer.new()
	_decision_box.add_theme_constant_override("separation", 14)
	_decision_box.visible = false
	vbox.add_child(_decision_box)

	_donate_btn = Button.new()
	_donate_btn.text = "放进玻璃海洋馆"
	_donate_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_donate_btn.custom_minimum_size = Vector2(0, 80)
	_donate_btn.pressed.connect(_on_donate)
	_decision_box.add_child(_donate_btn)

	_sell_btn = Button.new()
	_sell_btn.text = "换成贝壳"
	_sell_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_sell_btn.custom_minimum_size = Vector2(0, 80)
	_sell_btn.pressed.connect(_on_sell)
	_decision_box.add_child(_sell_btn)

	_status_label = Label.new()
	_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status_label.add_theme_font_size_override("font_size", 25)
	_status_label.add_theme_color_override("font_color", Color(0.75, 0.94, 1.0))
	vbox.add_child(_status_label)

	_update_period_header()

func _update_period_header() -> void:
	var pool := Catalog.get_species_for_period(_period["id"])
	var now := Time.get_datetime_dict_from_system()
	_time_label.text = "当前现实时间：%02d:%02d [%s] · 本时段出没 %d 种海鱼（不同时段会刷新不同鱼群与鲨鱼！）" % [
		int(now["hour"]), int(now["minute"]), _period["name"], pool.size()
	]
	_status_label.text = "观察海面下游动的鱼影（带三角背鳍的是大型鲨鱼/翻车鱼！），点“向海面抛竿”开始钓鱼。"

func _spawn_sea_shadows() -> void:
	_shadows.clear()
	var pool := Catalog.get_species_for_period(_period["id"])
	for _i in range(4):
		var sp: Dictionary = pool[randi() % pool.size()]
		var r := 16.0
		var sh: String = sp["shadow"]
		if sh.find("特大") != -1:
			r = 42.0
		elif sh.find("大") != -1:
			r = 32.0
		elif sh.find("中") != -1:
			r = 24.0
		elif sh.find("特小") != -1:
			r = 12.0
		_shadows.append({
			"sp": sp,
			"x": randf_range(260.0, 840.0),
			"y": randf_range(260.0, 440.0),
			"vx": randf_range(22.0, 48.0) * (1.0 if randi() % 2 == 0 else -1.0),
			"r": r
		})

func _draw_sea() -> void:
	var w := _sea_canvas.size.x
	var h := _sea_canvas.size.y
	# 随现实时间动态变化的天空与海面颜色
	_sea_canvas.draw_rect(Rect2(0, 0, w, h * 0.40), _period["sky"])
	if _period["id"] == "night":
		for sx in [120, 260, 480, 670, 820]:
			_sea_canvas.draw_circle(Vector2(sx, 40 + (sx % 65)), 2.5, Color(1.0, 0.98, 0.85, 0.85))
		_sea_canvas.draw_circle(Vector2(w * 0.82, 74), 30, Color(0.98, 0.95, 0.78))
	else:
		_sea_canvas.draw_circle(Vector2(w * 0.82, 74), 36, Color(1.0, 0.92, 0.65))

	_sea_canvas.draw_rect(Rect2(0, h * 0.40, w, h * 0.60), _period["sea"])
	# 海面波光
	for i in range(6):
		var wy := h * 0.46 + i * 38.0
		var wx := fmod(_time_acc * (18.0 + i * 5.0) + i * 160.0, w)
		_sea_canvas.draw_line(Vector2(wx, wy), Vector2(wx + 54, wy), Color(1.0, 1.0, 1.0, 0.22), 2.5)

	# 游动中的水下鱼影（含鲨鱼背鳍！）
	for sh in _shadows:
		var pos := Vector2(sh["x"], sh["y"])
		var dir := 1.0 if float(sh["vx"]) >= 0.0 else -1.0
		var r := float(sh["r"])
		var col := Color(0.02, 0.09, 0.16, 0.62)
		_sea_canvas.draw_circle(pos, r * 0.55, col)
		_sea_canvas.draw_circle(pos + Vector2(dir * r * 0.35, 0), r * 0.42, col)
		var tail := PackedVector2Array([
			pos - Vector2(dir * r * 0.45, 0),
			pos - Vector2(dir * r * 1.05, -r * 0.4),
			pos - Vector2(dir * r * 1.05, r * 0.4)
		])
		_sea_canvas.draw_colored_polygon(tail, col)
		if bool(sh["sp"]["has_fin"]):
			var fin := PackedVector2Array([
				pos + Vector2(-dir * 4, -r * 0.25),
				pos + Vector2(dir * 12, -r * 0.25),
				pos + Vector2(-dir * 8, -r * 0.95)
			])
			_sea_canvas.draw_colored_polygon(fin, Color(0.04, 0.12, 0.20, 0.85))

	# 左侧海边木码头
	_sea_canvas.draw_rect(Rect2(0, h - 78, w * 0.34, 78), Color(0.54, 0.36, 0.22))
	var rod_tip := Vector2(w * 0.32, h - 200)
	_sea_canvas.draw_line(Vector2(w * 0.14, h - 68), rod_tip, Color(0.26, 0.18, 0.12), 5.0)

	# 浮标与咬钩水花
	if _state == "waiting" or _state == "biting":
		var bob_y := h * 0.68 + sin(_time_acc * 4.2) * 7.0
		if _state == "biting":
			bob_y += 22.0 + sin(_time_acc * 26.0) * 10.0
			_sea_canvas.draw_arc(Vector2(w * 0.60, bob_y), 28.0 + sin(_time_acc * 18.0) * 10.0, 0, TAU, 24, Color(0.96, 0.98, 1.0, 0.9), 3.5)
		var bob := Vector2(w * 0.60, bob_y)
		_sea_canvas.draw_line(rod_tip, bob, Color(0.95, 0.98, 1.0, 0.8), 2.0)
		_sea_canvas.draw_circle(bob, 13.0, Color(0.96, 0.30, 0.24))
		_sea_canvas.draw_circle(bob + Vector2(0, 6), 10.0, Color(0.98, 0.98, 0.98))

func _on_cast_btn() -> void:
	if _state == "idle":
		_decision_box.visible = false
		_state = "waiting"
		_wait_timer = randf_range(1.4, 2.8)
		# 从当前海面鱼影中选一只准备咬钩
		var chosen_sh: Dictionary = _shadows[randi() % _shadows.size()]
		_target_species = chosen_sh["sp"]
		_cast_btn.text = "浮标漂浮中... 静候咬钩"
		_status_label.text = "一个【%s】鱼影正在悄悄靠近你的浮标..." % _target_species["shadow"]
	elif _state == "waiting":
		_state = "idle"
		_cast_btn.text = "向海面抛竿"
		_status_label.text = "提竿太早把鱼吓跑啦！再重新抛竿吧。"
		_spawn_sea_shadows()
	elif _state == "biting":
		if _cursor >= 32.0 and _cursor <= 80.0:
			var sp := _target_species
			var sz := snappedf(randf_range(float(sp["min_cm"]), float(sp["max_cm"])), 0.1)
			var is_new := true
			for existing in GameState.data["aquarium"]["fish"]:
				if str(existing.get("id", "")) == str(sp["id"]) or str(existing["name"]) == str(sp["name"]):
					is_new = false
					break
			_pending_catch = {
				"id": sp["id"], "name": sp["name"], "en": sp["en"],
				"size_cm": sz, "rarity": sp["rarity"], "price": sp["price"],
				"color": sp["color"], "has_fin": sp["has_fin"], "fed": true
			}
			_state = "caught"
			_cast_btn.visible = false
			_decision_box.visible = true
			_sell_btn.text = "卖掉换 +%d 贝壳" % int(sp["price"])
			var new_tag := "【首次捕获 NEW!】" if is_new else "【已收录】"
			_status_label.text = "🎉 %s 钓到了【%s】(%s · %.1f cm · %s)！\n%s\n你想把它放进海洋馆，还是换成贝壳？" % [
				new_tag, sp["name"], sp["en"], sz, sp["rarity"], sp["fact"]
			]
			GameState.speak_tts("太棒了，钓到一条" + str(sp["name"]), "zh")
		else:
			_state = "idle"
			_cast_btn.text = "再次抛竿"
			_status_label.text = "哎呀脱钩了！下次在进度条 32~80 区间点收竿哦。"
			_spawn_sea_shadows()

func _on_donate() -> void:
	if _pending_catch.is_empty():
		return
	GameState.add_caught_fish(_pending_catch)
	_status_label.text = "已将【%s】送往玻璃海洋馆！去“海洋水族馆”就能看到它在馆里游动了 (+22 经验)。" % _pending_catch["name"]
	_reset_after_decision()

func _on_sell() -> void:
	if _pending_catch.is_empty():
		return
	var price := int(_pending_catch.get("price", 20))
	GameState.reward_activity(12, 1, price)
	_status_label.text = "已把【%s】卖给港口鱼市，获得 +%d 贝壳！" % [_pending_catch["name"], price]
	_reset_after_decision()

func _reset_after_decision() -> void:
	_pending_catch = {}
	_state = "idle"
	_decision_box.visible = false
	_cast_btn.visible = true
	_cast_btn.text = "继续抛竿钓鱼"
	_spawn_sea_shadows()

func _process(delta: float) -> void:
	_time_acc += delta
	var w := maxf(400.0, _sea_canvas.size.x)
	for sh in _shadows:
		sh["x"] = float(sh["x"]) + float(sh["vx"]) * delta
		if float(sh["x"]) > w - 60.0:
			sh["vx"] = -abs(float(sh["vx"]))
		elif float(sh["x"]) < 240.0:
			sh["vx"] = abs(float(sh["vx"]))

	if _state == "waiting":
		_wait_timer -= delta
		if _wait_timer <= 0.0:
			_state = "biting"
			_cursor = 10.0
			_dir = 1.0
			_cast_btn.text = "鱼咬钩了！！立刻收竿！！"
			_status_label.text = "噗通！浮标沉下去了！趁进度条在 32~80 之间点击收竿！"
	elif _state == "biting":
		_cursor += _dir * delta * 104.0
		if _cursor >= 100.0:
			_cursor = 100.0
			_dir = -1.0
		elif _cursor <= 0.0:
			_cursor = 0.0
			_dir = 1.0
		_bar.value = _cursor
	_sea_canvas.queue_redraw()
