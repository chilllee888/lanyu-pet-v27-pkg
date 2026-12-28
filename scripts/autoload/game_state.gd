extends Node

signal state_changed

const SAVE_PATH := "user://lanyu_save_v2.json"

var data: Dictionary = {
	"player": {
		"shells": 180,
		"active_pet_id": "frost_fox",
		"scene_mode": "home" # "home" | "island"
	},
	"pets": {
		"frost_fox": {
			"name": "霜汐狐",
			"title": "雪白冰蓝围巾小狐狸",
			"element": "水 / 冰",
			"stage": 1,
			"level": 1,
			"xp": 0,
			"xp_to_next": 100,
			"intimacy": 30,
			"mood": 90,
			"skills": ["汐雾轻拍", "冰晶共鸣"],
			"lines_zh": [
				"唔~ 摸头好舒服，今天也要一起练琴吗？",
				"我刚帮鹿角蕨喷了一点微凉的水雾哦！",
				"外面的海风很温柔，要去小岛码头钓鱼吗？"
			],
			"lines_en": [
				"That feels so cozy! Shall we practice together?",
				"I just misted the staghorn fern for you!"
			]
		},
		"celestial_whale": {
			"name": "星澜幼鲸",
			"title": "悬浮星河半透明小鲸",
			"element": "水 / 星界",
			"stage": 1,
			"level": 1,
			"xp": 0,
			"xp_to_next": 100,
			"intimacy": 25,
			"mood": 92,
			"skills": ["星潮回响", "微光加湿"],
			"lines_zh": [
				"呜——我游过水族馆时，小丑鱼跟我打招呼啦。",
				"听音的时候别紧张，我把旋律星光浮在空中陪你。"
			],
			"lines_en": [
				"The clownfish said hello to me in the aquarium!",
				"Take a deep breath and listen to the notes."
			]
		},
		"lantern_raccoon": {
			"name": "暖灯小浣熊",
			"title": "提灯暮紫小鹿角浣熊",
			"element": "火 / 光",
			"stage": 1,
			"level": 1,
			"xp": 0,
			"xp_to_next": 100,
			"intimacy": 28,
			"mood": 88,
			"skills": ["暖灯补光", "灶台小帮手"],
			"lines_zh": [
				"厨房飘出蒜香黄油味了！我提着灯在旁边给你照亮。",
				"阴雨天光线暗，我用尾巴灯笼给蝴蝶兰补补光~"
			],
			"lines_en": [
				"Something smells delicious in the kitchen!",
				"My tail lantern keeps the orchids warm and cozy."
			]
		}
	},
	"plants": [
		{
			"id": "phalaenopsis",
			"name": "蝴蝶兰 · 粉晕斑点",
			"en": "Phalaenopsis Orchid",
			"mount": "透光陶盆 + 水苔",
			"moisture": 58,
			"humidity": 65,
			"growth": 42,
			"stage_names": ["营养生长期", "抽花剑孕蕾", "满枝爆花期"],
			"tip": "观察气根：银白色表示该浇水，翠绿色则无需频繁补水，忌积水烂根。"
		},
		{
			"id": "staghorn_fern",
			"name": "上板鹿角蕨 · 银鹿",
			"en": "Staghorn Fern (Platycerium)",
			"mount": "炭化杉木板挂墙",
			"moisture": 52,
			"humidity": 60,
			"growth": 35,
			"stage_names": ["幼苗初上板", "营养叶包板", "双叉孢子叶展姿"],
			"tip": "喜散射光与高空气湿度，叶片有星状毛切忌用力擦拭，适合喷雾或浸盆。"
		},
		{
			"id": "monstera",
			"name": "龟背竹 · 奶油白锦苗",
			"en": "Monstera Deliciosa",
			"mount": "粗陶深盆 + 颗粒树皮土",
			"moisture": 66,
			"humidity": 70,
			"growth": 50,
			"stage_names": ["心形未开背", "初次开背裂叶", "满背多孔大叶"],
			"tip": "明亮散射光能促进新叶开背与白锦稳定，土表干透两指再浇透。"
		}
	],
	"aquarium": {
		"water_quality": 92,
		"fish": [
			{"name": "眼斑小丑鱼", "en": "Ocellaris Clownfish", "size_cm": 8.4, "rarity": "常见", "fed": true},
			{"name": "蓝倒吊", "en": "Regal Blue Tang", "size_cm": 15.8, "rarity": "稀有", "fed": true}
		]
	},
	"cooking": {
		"completed_recipes": []
	},
	"settings": {
		"bilingual_pet_voice": true,
		"night_rain_mode": true
	}
}

func _ready() -> void:
	load_game()

func get_active_pet() -> Dictionary:
	var pid: String = data["player"]["active_pet_id"]
	return data["pets"][pid]

func switch_active_pet(pid: String) -> void:
	if data["pets"].has(pid):
		data["player"]["active_pet_id"] = pid
		save_game()
		state_changed.emit()

func save_game() -> void:
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(data, "\t"))
		f.close()

func load_game() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if not f:
		return
	var parsed = JSON.parse_string(f.get_as_text())
	f.close()
	if typeof(parsed) == TYPE_DICTIONARY:
		_merge_dict(data, parsed)

func _merge_dict(target: Dictionary, source: Dictionary) -> void:
	for k in source.keys():
		if target.has(k) and typeof(target[k]) == TYPE_DICTIONARY and typeof(source[k]) == TYPE_DICTIONARY:
			_merge_dict(target[k], source[k])
		else:
			target[k] = source[k]

func reward_activity(xp_gain: int, intimacy_gain: int, shells_gain: int) -> Dictionary:
	var pet := get_active_pet()
	pet["xp"] += xp_gain
	pet["intimacy"] = min(100, int(pet["intimacy"]) + intimacy_gain)
	pet["mood"] = min(100, int(pet["mood"]) + 4)
	data["player"]["shells"] = int(data["player"]["shells"]) + shells_gain

	var leveled_up := false
	var evolved := false
	while int(pet["xp"]) >= int(pet["xp_to_next"]):
		pet["xp"] = int(pet["xp"]) - int(pet["xp_to_next"])
		pet["level"] = int(pet["level"]) + 1
		pet["xp_to_next"] = int(int(pet["xp_to_next"]) * 1.25)
		leveled_up = true
		if int(pet["level"]) == 5 and int(pet["stage"]) == 1:
			pet["stage"] = 2
			evolved = true
		elif int(pet["level"]) == 12 and int(pet["stage"]) == 2:
			pet["stage"] = 3
			evolved = true

	save_game()
	state_changed.emit()
	return {"leveled_up": leveled_up, "evolved": evolved}

func pet_interact() -> String:
	var pet := get_active_pet()
	pet["mood"] = min(100, int(pet["mood"]) + 4)
	pet["intimacy"] = min(100, int(pet["intimacy"]) + 1)
	save_game()
	state_changed.emit()
	var lines: Array = pet["lines_zh"]
	var chosen := str(lines[randi() % lines.size()])
	speak_tts(chosen, "zh")
	return chosen

func add_caught_fish(fish_entry: Dictionary) -> void:
	data["aquarium"]["fish"].append(fish_entry)
	reward_activity(22, 2, 15)

func complete_recipe(recipe_id: String) -> void:
	var done: Array = data["cooking"]["completed_recipes"]
	if not done.has(recipe_id):
		done.append(recipe_id)
	reward_activity(30, 4, 25)

func speak_tts(text: String, lang_prefix: String = "zh") -> void:
	var voices := DisplayServer.tts_get_voices_for_language(lang_prefix)
	if voices.size() > 0:
		DisplayServer.tts_stop()
		DisplayServer.tts_speak(text, voices[0], 72, 1.08, 1.0)
