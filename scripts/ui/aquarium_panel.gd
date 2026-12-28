extends PanelContainer

signal closed

const Catalog := preload("res://scripts/data/fish_catalog.gd")

var _tank_canvas: Control
var _swim_fish: Array = []
var _bubbles: Array = []
var _food_pellets: Array = []
var _status_label: Label
var _list_box: VBoxContainer
var _show_dex := false
var _dex_btn: Button
var _time_acc := 0.0

func _ready() -> void:
	_build_ui()
	_sync_tank()

func _build_ui() -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.04, 0.11, 0.18, 0.95)
	style.set_corner_radius_all(24)
	style.set_content_margin_all(24)
	style.border_color = Color(0.60, 0.90, 1.0, 0.30)
	style.set_border_width_all(2)
	add_theme_stylebox_override("panel", style)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 14)
	add_child(vbox)

	var header := HBoxContainer.new()
	vbox.add_child(header)

	var title := Label.new()
	title.text = "澜屿玻璃海洋水族馆"
	title.add_theme_font_size_override("font_size", 32)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)

	var close_btn := Button.new()
	close_btn.text = "离开"
	close_btn.custom_minimum_size = Vector2(140, 62)
	close_btn.pressed.connect(func(): closed.emit())
	header.add_child(close_btn)

	_tank_canvas = Control.new()
	_tank_canvas.custom_minimum_size = Vector2(0, 500)
	_tank_canvas.clip_contents = true
	_tank_canvas.draw.connect(_draw_tank)
	vbox.add_child(_tank_canvas)

	var ctrl := HBoxContainer.new()
	ctrl.add_theme_constant_override("separation", 10)
	vbox.add_child(ctrl)

	var feed_btn := Button.new()
	feed_btn.text = "撒鱼食"
	feed_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	feed_btn.custom_minimum_size = Vector2(0, 68)
	feed_btn.pressed.connect(_drop_food)
	ctrl.add_child(feed_btn)

	var clean_btn := Button.new()
	clean_btn.text = "换水保洁"
	clean_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	clean_btn.custom_minimum_size = Vector2(0, 68)
	clean_btn.pressed.connect(func():
		GameState.data["aquarium"]["water_quality"] = 100
		GameState.reward_activity(10, 1, 6)
		_status_label.text = "水质恢复 100% 清澈！去海边不同时段钓鱼可以解锁更多稀有鱼哦。"
	)
	ctrl.add_child(clean_btn)

	_dex_btn = Button.new()
	_dex_btn.text = "18种鱼类图鉴"
	_dex_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_dex_btn.custom_minimum_size = Vector2(0, 68)
	_dex_btn.pressed.connect(func():
		_show_dex = not _show_dex
		_dex_btn.text = "查看馆内鱼群" if _show_dex else "18种鱼类图鉴"
		_rebuild_list()
	)
	ctrl.add_child(_dex_btn)

	_status_label = Label.new()
	_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status_label.add_theme_font_size_override("font_size", 24)
	_status_label.add_theme_color_override("font_color", Color(0.68, 0.92, 1.0))
	vbox.add_child(_status_label)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.custom_minimum_size = Vector2(0, 260)
	vbox.add_child(scroll)

	_list_box = VBoxContainer.new()
	_list_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list_box.add_theme_constant_override("separation", 8)
	scroll.add_child(_list_box)

	for _i in range(16):
		_bubbles.append({"x": randf_range(40.0, 900.0), "y": randf_range(40.0, 480.0), "r": randf_range(4.0, 11.0), "spd": randf_range(26.0, 64.0)})

func _get_collected_ids() -> Dictionary:
	var set_map := {}
	for f in GameState.data["aquarium"]["fish"]:
		if f.has("id"):
			set_map[str(f["id"])] = true
		for sp in Catalog.SPECIES:
			if sp["name"] == f["name"]:
				set_map[str(sp["id"])] = true
	return set_map

func _sync_tank() -> void:
	var fishes: Array = GameState.data["aquarium"]["fish"]
	var collected := _get_collected_ids()
	_status_label.text = "海洋馆收容：%d 条 | 图鉴进度：%d / %d 种 | 水质 %d%%（去“海边钓鱼”放进更多真鱼！）" % [
		fishes.size(), collected.size(), Catalog.SPECIES.size(), int(GameState.data["aquarium"]["water_quality"])
	]
	_swim_fish.clear()
	for f in fishes:
		var col := Color(0.98, 0.48, 0.14)
		if f.has("color") and typeof(f["color"]) == TYPE_ARRAY and f["color"].size() >= 3:
			col = Color(float(f["color"][0]), float(f["color"][1]), float(f["color"][2]))
		elif str(f["name"]).find("蓝") != -1:
			col = Color(0.18, 0.50, 0.96)
		var is_shark := bool(f.get("has_fin", false)) or str(f["name"]).find("鲨") != -1
		var sz := clampf(float(f["size_cm"]) * 0.55 + 16.0, 20.0, 68.0)
		_swim_fish.append({
			"x": randf_range(80.0, 780.0),
			"y": randf_range(75.0, 385.0),
			"vx": randf_range(42.0, 92.0) * (1.0 if randi() % 2 == 0 else -1.0),
			"color": col,
			"size": sz,
			"is_clown": str(f["name"]).find("小丑") != -1,
			"is_shark": is_shark
		})
	_rebuild_list()

func _rebuild_list() -> void:
	for c in _list_box.get_children():
		c.queue_free()
	if not _show_dex:
		var fishes: Array = GameState.data["aquarium"]["fish"]
		for idx in range(fishes.size() - 1, -1, -1):
			var f: Dictionary = fishes[idx]
			var btn := Button.new()
			btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
			btn.custom_minimum_size = Vector2(0, 60)
			btn.text = " [%s] %s (%s) · %.1f cm" % [f["rarity"], f["name"], f["en"], float(f["size_cm"])]
			btn.pressed.connect(func(): GameState.speak_tts(str(f["en"]), "en"))
			_list_box.add_child(btn)
	else:
		var collected := _get_collected_ids()
		for sp in Catalog.SPECIES:
			var got := collected.has(str(sp["id"]))
			var btn := Button.new()
			btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
			btn.custom_minimum_size = Vector2(0, 60)
			if got:
				btn.text = " ✓ [%s] %s (%s) · 出没：%s" % [sp["rarity"], sp["name"], sp["en"], sp["time_txt"]]
				btn.pressed.connect(func(): GameState.speak_tts(str(sp["en"]), "en"))
			else:
				btn.text = " ？ [%s] 未捕获 · 鱼影：%s · 出没：%s" % [sp["rarity"], sp["shadow"], sp["time_txt"]]
			_list_box.add_child(btn)

func _drop_food() -> void:
	for _i in range(7):
		_food_pellets.append({"x": randf_range(140.0, 780.0), "y": 24.0})
	GameState.reward_activity(8, 1, 5)
	_status_label.text = "撒下鱼食啦！鱼群正在悠闲地吃食~"

func _draw_tank() -> void:
	var w := _tank_canvas.size.x
	var h := _tank_canvas.size.y
	_tank_canvas.draw_rect(Rect2(0, 0, w, h), Color(0.04, 0.24, 0.40))
	_tank_canvas.draw_rect(Rect2(0, 0, w, h * 0.32), Color(0.10, 0.42, 0.62, 0.55))
	_tank_canvas.draw_rect(Rect2(0, h - 55, w, 55), Color(0.76, 0.70, 0.54))
	_tank_canvas.draw_circle(Vector2(w * 0.16, h - 58), 44, Color(0.92, 0.45, 0.52, 0.85))
	_tank_canvas.draw_circle(Vector2(w * 0.24, h - 46), 34, Color(0.68, 0.42, 0.85, 0.85))
	_tank_canvas.draw_circle(Vector2(w * 0.82, h - 55), 48, Color(0.26, 0.76, 0.64, 0.85))

	for b in _bubbles:
		_tank_canvas.draw_arc(Vector2(b["x"], b["y"]), float(b["r"]), 0, TAU, 16, Color(0.85, 0.96, 1.0, 0.45), 2.0)
	for p in _food_pellets:
		_tank_canvas.draw_circle(Vector2(p["x"], p["y"]), 5.5, Color(0.95, 0.75, 0.32))

	for f in _swim_fish:
		var pos := Vector2(f["x"], f["y"])
		var dir := 1.0 if float(f["vx"]) >= 0.0 else -1.0
		var sz := float(f["size"])
		var col: Color = f["color"]
		var tail_x := pos.x - dir * sz * 0.85
		var tail_pts := PackedVector2Array([
			Vector2(pos.x - dir * sz * 0.35, pos.y),
			Vector2(tail_x, pos.y - sz * 0.42),
			Vector2(tail_x, pos.y + sz * 0.42)
		])
		_tank_canvas.draw_colored_polygon(tail_pts, col.darkened(0.12))
		_tank_canvas.draw_circle(pos, sz * 0.48, col)
		_tank_canvas.draw_circle(pos + Vector2(dir * sz * 0.26, 0), sz * 0.36, col)
		if f["is_clown"]:
			_tank_canvas.draw_rect(Rect2(pos.x - 4, pos.y - sz * 0.40, 8, sz * 0.80), Color(0.98, 0.98, 0.98))
		if f["is_shark"]:
			var fin := PackedVector2Array([
				Vector2(pos.x - dir * 6, pos.y - sz * 0.35),
				Vector2(pos.x + dir * 10, pos.y - sz * 0.35),
				Vector2(pos.x - dir * 8, pos.y - sz * 0.82)
			])
			_tank_canvas.draw_colored_polygon(fin, col.darkened(0.18))
		_tank_canvas.draw_circle(pos + Vector2(dir * sz * 0.38, -sz * 0.12), 4.2, Color(0.05, 0.08, 0.12))

func _process(delta: float) -> void:
	_time_acc += delta
	var w := maxf(400.0, _tank_canvas.size.x)
	var h := maxf(300.0, _tank_canvas.size.y)
	for b in _bubbles:
		b["y"] = float(b["y"]) - float(b["spd"]) * delta
		if float(b["y"]) < 10.0:
			b["y"] = h - 45.0
			b["x"] = randf_range(40.0, w - 40.0)
	for i in range(_food_pellets.size() - 1, -1, -1):
		_food_pellets[i]["y"] = float(_food_pellets[i]["y"]) + 42.0 * delta
		if float(_food_pellets[i]["y"]) > h - 60.0:
			_food_pellets.remove_at(i)
	for f in _swim_fish:
		f["x"] = float(f["x"]) + float(f["vx"]) * delta
		f["y"] = clamp(float(f["y"]) + sin(_time_acc * 2.0 + float(f["size"])) * 14.0 * delta, 55.0, h - 95.0)
		if float(f["x"]) > w - 55.0:
			f["vx"] = -abs(float(f["vx"]))
		elif float(f["x"]) < 55.0:
			f["vx"] = abs(float(f["vx"]))
	_tank_canvas.queue_redraw()
