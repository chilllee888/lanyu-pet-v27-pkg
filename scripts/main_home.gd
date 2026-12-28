extends Control

# 澜屿居 v2.5：高精实景 + 透明动态宠物 + 精致毛玻璃中文 UI
# 彻底替换灰盒白模，手机安装后直接呈现概念图级质感

const UIThemeHelper := preload("res://scripts/ui/ui_theme.gd")
const PlantPanelScript := preload("res://scripts/ui/plant_care_panel.gd")
const CookingPanelScript := preload("res://scripts/ui/cooking_panel.gd")
const FishingPierScript := preload("res://scripts/ui/fishing_pier_panel.gd")
const AquariumPanelScript := preload("res://scripts/ui/aquarium_panel.gd")
const EarPanelScript := preload("res://scripts/ui/ear_training_panel.gd")
const EngPanelScript := preload("res://scripts/ui/english_panel.gd")

const TEX_HOME := preload("res://assets/bg_home_rainy.jpg")
const TEX_ISLAND := preload("res://assets/bg_island.jpg")
const TEX_PLANTS := preload("res://assets/bg_plants.jpg")
const TEX_SECRET := preload("res://assets/bg_secret_realm.jpg")

const TEX_FOX := preload("res://assets/pet_frost_fox.png")
const TEX_WHALE := preload("res://assets/pet_celestial_whale.png")
const TEX_RACCOON := preload("res://assets/pet_lantern_raccoon.png")

var _bg_rect: TextureRect
var _tint_overlay: ColorRect
var _pets_layer: Control
var _island_pins_layer: Control

var _fox_btn: TextureButton
var _whale_btn: TextureButton
var _raccoon_btn: TextureButton
var _fox_base_pos := Vector2(120, 1100)
var _whale_base_pos := Vector2(560, 560)
var _raccoon_base_pos := Vector2(570, 1130)
var _bounce_timers := {"frost_fox": 0.0, "celestial_whale": 0.0, "lantern_raccoon": 0.0}

var _hud_layer: Control
var _status_label: Label
var _speech_panel: PanelContainer
var _speech_label: Label
var _scene_btn: Button
var _restore_btn: Button
var _modal_holder: Control
var _active_panel: Control = null

var _scene_mode := "home" # "home" | "island" | "secret"
var _time_acc := 0.0
var _fx_layer: Control

func _ready() -> void:
	_setup_global_theme()
	_build_backdrop()
	_build_interactive_pets()
	_build_island_pins()
	_build_fx_layer()
	_build_hud()
	_apply_scene_mode()
	_refresh_hud()
	GameState.state_changed.connect(_refresh_hud)

func _setup_global_theme() -> void:
	var sys_font := SystemFont.new()
	sys_font.font_names = PackedStringArray([
		"Noto Sans CJK SC", "Noto Sans SC", "Droid Sans Fallback",
		"PingFang SC", "Microsoft YaHei", "sans-serif"
	])
	var t := Theme.new()
	t.default_font = sys_font
	t.default_font_size = 26

	var btn_normal := StyleBoxFlat.new()
	btn_normal.bg_color = Color(0.11, 0.15, 0.22, 0.78)
	btn_normal.border_color = Color(1.0, 0.97, 0.90, 0.26)
	btn_normal.set_border_width_all(2)
	btn_normal.set_corner_radius_all(18)
	btn_normal.set_content_margin_all(10)

	var btn_pressed := btn_normal.duplicate()
	btn_pressed.bg_color = Color(0.82, 0.63, 0.35, 0.88)
	btn_pressed.border_color = Color(1.0, 0.94, 0.78, 0.75)

	t.set_stylebox("normal", "Button", btn_normal)
	t.set_stylebox("hover", "Button", btn_pressed)
	t.set_stylebox("pressed", "Button", btn_pressed)
	t.set_color("font_color", "Button", Color(0.98, 0.97, 0.94))
	get_tree().root.theme = t

func _build_backdrop() -> void:
	_bg_rect = TextureRect.new()
	_bg_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_bg_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_bg_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_bg_rect.texture = TEX_HOME
	add_child(_bg_rect)

	_tint_overlay = ColorRect.new()
	_tint_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_tint_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tint_overlay.color = Color(0.0, 0.0, 0.0, 0.0)
	add_child(_tint_overlay)

func _make_pet_button(tex: Texture2D, target_size: Vector2, pos: Vector2, pet_id: String) -> TextureButton:
	var tb := TextureButton.new()
	tb.texture_normal = tex
	tb.ignore_texture_size = true
	tb.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
	tb.size = target_size
	tb.position = pos
	tb.pivot_offset = Vector2(target_size.x * 0.5, target_size.y * 0.85)
	tb.pressed.connect(_on_pet_tapped.bind(pet_id, tb))
	_pets_layer.add_child(tb)
	return tb

func _build_interactive_pets() -> void:
	_pets_layer = Control.new()
	_pets_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	_pets_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_pets_layer)

	_whale_btn = _make_pet_button(TEX_WHALE, Vector2(360, 360), _whale_base_pos, "celestial_whale")
	_fox_btn = _make_pet_button(TEX_FOX, Vector2(380, 380), _fox_base_pos, "frost_fox")
	_raccoon_btn = _make_pet_button(TEX_RACCOON, Vector2(350, 350), _raccoon_base_pos, "lantern_raccoon")

func _build_island_pins() -> void:
	_island_pins_layer = Control.new()
	_island_pins_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	_island_pins_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_island_pins_layer.visible = false
	add_child(_island_pins_layer)

	var pins := [
		{"text": "进入海景家园", "pos": Vector2(220, 480), "cb": func(): _set_scene("home")},
		{"text": "玻璃海洋水族馆", "pos": Vector2(660, 600), "cb": func(): _open_modal(AquariumPanelScript)},
		{"text": "海边钓鱼码头", "pos": Vector2(630, 1020), "cb": func(): _open_modal(FishingPierScript)},
		{"text": "退潮秘境 (HD-2D)", "pos": Vector2(90, 920), "cb": func(): _set_scene("secret")}
	]
	for p in pins:
		var b := Button.new()
		b.text = p["text"]
		b.position = p["pos"]
		b.custom_minimum_size = Vector2(270, 74)
		UIThemeHelper.style_button(b, true, 24)
		b.pressed.connect(p["cb"])
		_island_pins_layer.add_child(b)

func _build_fx_layer() -> void:
	_fx_layer = Control.new()
	_fx_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fx_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_fx_layer)

func _build_hud() -> void:
	_hud_layer = Control.new()
	_hud_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	_hud_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_hud_layer)

	# 顶部精致毛玻璃状态卡
	var top_card := PanelContainer.new()
	top_card.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top_card.offset_left = 26
	top_card.offset_right = -26
	top_card.offset_top = 48
	top_card.offset_bottom = 198
	top_card.add_theme_stylebox_override("panel", UIThemeHelper.make_glass_panel(Color(0.08, 0.11, 0.17, 0.72), 22, 18))
	_hud_layer.add_child(top_card)

	var top_vbox := VBoxContainer.new()
	top_vbox.add_theme_constant_override("separation", 10)
	top_card.add_child(top_vbox)

	var row1 := HBoxContainer.new()
	top_vbox.add_child(row1)

	_status_label = Label.new()
	_status_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_status_label.add_theme_font_size_override("font_size", 25)
	row1.add_child(_status_label)

	var atm_btn := Button.new()
	atm_btn.text = "暖灯/晴光"
	atm_btn.custom_minimum_size = Vector2(150, 54)
	atm_btn.pressed.connect(_toggle_atmosphere)
	row1.add_child(atm_btn)

	# 三宠快捷切换
	var pet_row := HBoxContainer.new()
	pet_row.add_theme_constant_override("separation", 10)
	top_vbox.add_child(pet_row)
	for entry in [["frost_fox", "霜汐狐"], ["celestial_whale", "星澜幼鲸"], ["lantern_raccoon", "暖灯小浣熊"]]:
		var pb := Button.new()
		pb.text = entry[1]
		pb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pb.custom_minimum_size = Vector2(0, 50)
		pb.pressed.connect(func():
			var node_ref := _fox_btn if entry[0] == "frost_fox" else (_whale_btn if entry[0] == "celestial_whale" else _raccoon_btn)
			_on_pet_tapped(entry[0], node_ref)
		)
		pet_row.add_child(pb)

	# 宠物毛玻璃语音气泡
	_speech_panel = PanelContainer.new()
	_speech_panel.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_speech_panel.offset_left = 34
	_speech_panel.offset_right = -34
	_speech_panel.offset_top = -395
	_speech_panel.offset_bottom = -308
	_speech_panel.add_theme_stylebox_override("panel", UIThemeHelper.make_glass_panel(Color(0.08, 0.12, 0.18, 0.76), 20, 14))
	_hud_layer.add_child(_speech_panel)

	_speech_label = Label.new()
	_speech_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_speech_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_speech_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_speech_label.add_theme_font_size_override("font_size", 25)
	_speech_label.text = "轻点地毯上的霜汐狐、暖灯小浣熊或空中的星澜幼鲸互动吧！"
	_speech_panel.add_child(_speech_label)

	# 底部半透明九宫格导航
	var nav_bg := PanelContainer.new()
	nav_bg.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	nav_bg.offset_left = 22
	nav_bg.offset_right = -22
	nav_bg.offset_top = -292
	nav_bg.offset_bottom = -24
	nav_bg.add_theme_stylebox_override("panel", UIThemeHelper.make_glass_panel(Color(0.07, 0.10, 0.15, 0.66), 26, 14))
	_hud_layer.add_child(nav_bg)

	var nav := GridContainer.new()
	nav.columns = 3
	nav.add_theme_constant_override("h_separation", 12)
	nav.add_theme_constant_override("v_separation", 12)
	nav_bg.add_child(nav)

	_add_nav_btn(nav, "植物花房", func(): _open_modal(PlantPanelScript))
	_add_nav_btn(nav, "海景厨房", func(): _open_modal(CookingPanelScript))
	_add_nav_btn(nav, "海边钓鱼", func(): _open_modal(FishingPierScript))
	_add_nav_btn(nav, "视唱练耳", func(): _open_modal(EarPanelScript))
	_add_nav_btn(nav, "英语学习", func(): _open_modal(EngPanelScript))
	_add_nav_btn(nav, "海洋水族馆", func(): _open_modal(AquariumPanelScript))
	_scene_btn = _add_nav_btn(nav, "逛澜屿小岛", func(): _set_scene("island" if _scene_mode != "island" else "home"), true)
	_add_nav_btn(nav, "HD-2D秘境", func(): _set_scene("secret" if _scene_mode != "secret" else "home"))
	_add_nav_btn(nav, "极简托管", _toggle_idle_mode)

	_restore_btn = Button.new()
	_restore_btn.text = "显示界面"
	_restore_btn.visible = false
	_restore_btn.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_restore_btn.offset_left = -200
	_restore_btn.offset_top = -100
	_restore_btn.offset_right = -28
	_restore_btn.offset_bottom = -30
	UIThemeHelper.style_button(_restore_btn, true, 22)
	_restore_btn.pressed.connect(_toggle_idle_mode)
	add_child(_restore_btn)

	_modal_holder = Control.new()
	_modal_holder.set_anchors_preset(Control.PRESET_FULL_RECT)
	_modal_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_modal_holder)

func _add_nav_btn(parent: Node, txt: String, cb: Callable, accent: bool = false) -> Button:
	var btn := Button.new()
	btn.text = txt
	btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn.size_flags_vertical = Control.SIZE_EXPAND_FILL
	btn.add_theme_font_size_override("font_size", 25)
	if accent:
		UIThemeHelper.style_button(btn, true, 18)
	btn.pressed.connect(cb)
	parent.add_child(btn)
	return btn

func _on_pet_tapped(pet_id: String, btn_node: Control) -> void:
	GameState.switch_active_pet(pet_id)
	_bounce_timers[pet_id] = 0.45
	var line := GameState.pet_interact()
	_speech_label.text = "【%s】%s" % [GameState.get_active_pet()["name"], line]
	_spawn_floating_heart(btn_node.position + Vector2(btn_node.size.x * 0.5, 40))

func _spawn_floating_heart(pos: Vector2) -> void:
	var lbl := Label.new()
	lbl.text = "♥ +1 好感"
	lbl.position = pos - Vector2(60, 0)
	lbl.add_theme_font_size_override("font_size", 28)
	lbl.add_theme_color_override("font_color", Color(1.0, 0.78, 0.45))
	_fx_layer.add_child(lbl)
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(lbl, "position:y", pos.y - 120, 0.9).set_ease(Tween.EASE_OUT)
	tw.tween_property(lbl, "modulate:a", 0.0, 0.9)
	tw.chain().tween_callback(lbl.queue_free)

func _set_scene(mode: String) -> void:
	_scene_mode = mode
	_apply_scene_mode()

func _apply_scene_mode() -> void:
	_pets_layer.visible = (_scene_mode == "home")
	_island_pins_layer.visible = (_scene_mode == "island")
	match _scene_mode:
		"home":
			_bg_rect.texture = TEX_HOME
			_scene_btn.text = "逛澜屿小岛"
			_speech_label.text = "回到雨夜海港家园了，点任意宠物即可摸头和语音互动。"
		"island":
			_bg_rect.texture = TEX_ISLAND
			_scene_btn.text = "回室内家园"
			_speech_label.text = "动森式澜屿小岛：点地图上的金色路标直接前往各区域！"
		"plants":
			_bg_rect.texture = TEX_PLANTS
			_scene_btn.text = "回室内家园"
			_speech_label.text = "阳光植物角：点“植物花房”可以给蝴蝶兰、鹿角蕨和龟背竹浇水保湿。"
		"secret":
			_bg_rect.texture = TEX_SECRET
			_scene_btn.text = "回室内家园"
			_speech_label.text = "退潮秘境（HD-2D 像素世界）：Phase 3 将在此接入宝可梦式 3D 战斗与稀有精灵捕获！"

func _toggle_atmosphere() -> void:
	var night: bool = GameState.data["settings"]["night_rain_mode"]
	GameState.data["settings"]["night_rain_mode"] = not night
	GameState.save_game()
	if GameState.data["settings"]["night_rain_mode"]:
		_tint_overlay.color = Color(0.05, 0.10, 0.22, 0.14)
	else:
		_tint_overlay.color = Color(1.0, 0.88, 0.65, 0.10)

func _open_modal(script_res: GDScript) -> void:
	if _active_panel != null:
		_active_panel.queue_free()
	var panel: Control = script_res.new()
	panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	panel.offset_left = 22
	panel.offset_right = -22
	panel.offset_top = 86
	panel.offset_bottom = -50
	panel.closed.connect(func():
		if _active_panel != null:
			_active_panel.queue_free()
			_active_panel = null
	)
	_modal_holder.add_child(panel)
	_active_panel = panel

func _toggle_idle_mode() -> void:
	var hidden := _hud_layer.visible
	_hud_layer.visible = not hidden
	_restore_btn.visible = hidden

func _refresh_hud() -> void:
	var p := GameState.get_active_pet()
	var stage_names := ["幼年期", "成长期", "完全体"]
	var s_name: String = stage_names[clamp(int(p["stage"]) - 1, 0, 2)]
	_status_label.text = "%s (%s·Lv.%d) | 好感 %d | 经验 %d/%d | 贝壳 %d" % [
		p["name"], s_name, int(p["level"]),
		int(p["intimacy"]), int(p["xp"]), int(p["xp_to_next"]),
		int(GameState.data["player"]["shells"])
	]

func _process(delta: float) -> void:
	_time_acc += delta
	# 三只宠物自然呼吸、漂浮与点击弹跳微动效
	if _fox_btn:
		var b := maxf(0.0, float(_bounce_timers["frost_fox"]))
		_bounce_timers["frost_fox"] = max(0.0, b - delta)
		var jump := sin((b / 0.45) * PI) * 48.0 if b > 0.0 else 0.0
		_fox_btn.position = _fox_base_pos - Vector2(0, jump)
		var breath := 1.0 + sin(_time_acc * 2.5) * 0.024
		_fox_btn.scale = Vector2(1.0 / sqrt(breath), breath)

	if _raccoon_btn:
		var b2 := maxf(0.0, float(_bounce_timers["lantern_raccoon"]))
		_bounce_timers["lantern_raccoon"] = max(0.0, b2 - delta)
		var jump2 := sin((b2 / 0.45) * PI) * 44.0 if b2 > 0.0 else 0.0
		_raccoon_btn.position = _raccoon_base_pos - Vector2(0, jump2)
		var breath2 := 1.0 + sin(_time_acc * 2.2 + 1.1) * 0.024
		_raccoon_btn.scale = Vector2(1.0 / sqrt(breath2), breath2)

	if _whale_btn:
		var b3 := maxf(0.0, float(_bounce_timers["celestial_whale"]))
		_bounce_timers["celestial_whale"] = max(0.0, b3 - delta)
		var sway_x := sin(_time_acc * 0.9) * 34.0
		var sway_y := sin(_time_acc * 1.8) * 26.0 - (sin((b3 / 0.45) * PI) * 36.0 if b3 > 0.0 else 0.0)
		_whale_btn.position = _whale_base_pos + Vector2(sway_x, sway_y)
		_whale_btn.rotation = sin(_time_acc * 0.9) * 0.06
