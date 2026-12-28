extends RefCounted
class_name FishCatalog

# 时段划分（读取手机真实时间）:
# "morning" = 04:00 - 08:59 (清晨)
# "day"     = 09:00 - 16:59 (白天)
# "evening" = 17:00 - 20:59 (黄昏)
# "night"   = 21:00 - 03:59 (深夜)

const SPECIES := [
	# 全天 & 白天常见/稀有珊瑚鱼
	{"id": "clownfish", "name": "眼斑小丑鱼", "en": "Ocellaris Clownfish", "times": ["morning", "day", "evening", "night"], "time_txt": "全天", "shadow": "特小", "has_fin": false, "min_cm": 7.0, "max_cm": 11.0, "rarity": "常见", "price": 15, "color": [0.98, 0.45, 0.12], "fact": "与海葵共生，橘白条纹非常醒目。"},
	{"id": "blue_tang", "name": "蓝倒吊", "en": "Regal Blue Tang", "times": ["morning", "day", "evening"], "time_txt": "清晨/白天/黄昏", "shadow": "小", "has_fin": false, "min_cm": 14.0, "max_cm": 22.0, "rarity": "稀有", "price": 32, "color": [0.16, 0.46, 0.95], "fact": "宝蓝身体配鲜黄尾鳍，珊瑚礁里的明星鱼。"},
	{"id": "yellow_tang", "name": "黄高鳍刺尾鱼", "en": "Yellow Tang", "times": ["day"], "time_txt": "白天 (09-17点)", "shadow": "小", "has_fin": false, "min_cm": 12.0, "max_cm": 18.0, "rarity": "常见", "price": 22, "color": [0.98, 0.86, 0.18], "fact": "白天成群在阳光浅滩啃食藻类。"},
	{"id": "butterflyfish", "name": "人字蝴蝶鱼", "en": "Threadfin Butterflyfish", "times": ["morning", "day"], "time_txt": "清晨/白天", "shadow": "小", "has_fin": false, "min_cm": 13.0, "max_cm": 20.0, "rarity": "常见", "price": 20, "color": [0.98, 0.94, 0.72], "fact": "体侧有精致的斜纹和假眼斑用来迷惑天敌。"},
	{"id": "seahorse", "name": "线纹海马", "en": "Lined Seahorse", "times": ["morning", "day"], "time_txt": "清晨/白天", "shadow": "特小", "has_fin": false, "min_cm": 10.0, "max_cm": 16.0, "rarity": "稀有", "price": 35, "color": [0.92, 0.68, 0.36], "fact": "由海马爸爸育儿袋孵化的神奇海洋小精灵。"},
	{"id": "pufferfish", "name": "刺豚", "en": "Porcupinefish", "times": ["morning", "day", "evening"], "time_txt": "清晨/白天/黄昏", "shadow": "中", "has_fin": false, "min_cm": 24.0, "max_cm": 38.0, "rarity": "常见", "price": 26, "color": [0.85, 0.78, 0.56], "fact": "受惊时会吸水鼓成一个圆滚滚的刺球。"},
	{"id": "barred_knifejaw", "name": "条石鲷", "en": "Barred Knifejaw", "times": ["morning", "day", "evening", "night"], "time_txt": "全天", "shadow": "中", "has_fin": false, "min_cm": 28.0, "max_cm": 48.0, "rarity": "稀有", "price": 45, "color": [0.82, 0.85, 0.88], "fact": "黑白斑马纹礁石鱼，拉力很足。"},
	{"id": "red_snapper", "name": "真鲷", "en": "Red Snapper", "times": ["morning", "day", "evening", "night"], "time_txt": "全天", "shadow": "大", "has_fin": false, "min_cm": 38.0, "max_cm": 68.0, "rarity": "稀有", "price": 48, "color": [0.92, 0.36, 0.34], "fact": "通体樱红，是海港码头人气很高的吉祥鱼。"},
	{"id": "ocean_sunfish", "name": "翻车鱼", "en": "Ocean Sunfish", "times": ["morning", "day"], "time_txt": "清晨/白天 (04-17点)", "shadow": "带背鳍特大", "has_fin": true, "min_cm": 150.0, "max_cm": 240.0, "rarity": "珍稀", "price": 95, "color": [0.68, 0.76, 0.82], "fact": "喜欢在晴朗海面侧躺晒太阳的呆萌巨鱼。"},
	# 清晨 & 黄昏特色鱼群
	{"id": "sea_butterfly", "name": "冰海天使", "en": "Sea Butterfly", "times": ["morning", "night"], "time_txt": "清晨/深夜", "shadow": "特小", "has_fin": false, "min_cm": 2.5, "max_cm": 4.2, "rarity": "珍稀", "price": 60, "color": [0.62, 0.88, 1.0], "fact": "晶莹剔透、像小天使一样振翅游动。"},
	{"id": "tuna", "name": "蓝鳍金枪鱼", "en": "Bluefin Tuna", "times": ["morning", "evening"], "time_txt": "清晨/黄昏", "shadow": "特大", "has_fin": false, "min_cm": 140.0, "max_cm": 220.0, "rarity": "珍稀", "price": 110, "color": [0.22, 0.36, 0.65], "fact": "只在清晨与黄昏靠近码头的深海高速泳者。"},
	{"id": "ray", "name": "蓝点魔鬼鱼", "en": "Bluespotted Ray", "times": ["morning", "evening"], "time_txt": "清晨/黄昏", "shadow": "大", "has_fin": false, "min_cm": 35.0, "max_cm": 56.0, "rarity": "珍稀", "price": 72, "color": [0.35, 0.72, 0.85], "fact": "像在水底滑翔的蓝斑风筝，优雅又神秘。"},
	{"id": "reef_shark", "name": "黑鳍礁鲨", "en": "Blacktip Reef Shark", "times": ["evening", "night"], "time_txt": "黄昏/深夜 (17-04点)", "shadow": "带背鳍大", "has_fin": true, "min_cm": 85.0, "max_cm": 135.0, "rarity": "珍稀", "price": 120, "color": [0.54, 0.64, 0.74], "fact": "背鳍尖端带黑色印记，黄昏常在浅礁巡游。"},
	{"id": "hammerhead", "name": "双髻鲨", "en": "Hammerhead Shark", "times": ["evening", "night"], "time_txt": "黄昏/深夜 (17-04点)", "shadow": "带背鳍特大", "has_fin": true, "min_cm": 180.0, "max_cm": 290.0, "rarity": "史诗", "price": 160, "color": [0.48, 0.56, 0.66], "fact": "独特T字形头部赋予它360度全景视野。"},
	# 深夜专属传说级深海鱼
	{"id": "football_fish", "name": "深海灯笼鱼", "en": "Football Fish", "times": ["night"], "time_txt": "深夜 (21-04点)", "shadow": "大", "has_fin": false, "min_cm": 36.0, "max_cm": 55.0, "rarity": "珍稀", "price": 88, "color": [0.24, 0.22, 0.36], "fact": "头顶自带发光小灯笼，深夜才会浮近海岸。"},
	{"id": "oarfish", "name": "皇带鱼", "en": "Oarfish", "times": ["night"], "time_txt": "深夜 (21-04点)", "shadow": "特大", "has_fin": false, "min_cm": 320.0, "max_cm": 520.0, "rarity": "传说", "price": 220, "color": [0.88, 0.92, 0.98], "fact": "银色长身配绯红背鳍，被称为海底龙宫使者。"},
	{"id": "whale_shark", "name": "鲸鲨", "en": "Whale Shark", "times": ["evening", "night"], "time_txt": "黄昏/深夜 (17-04点)", "shadow": "带背鳍特大", "has_fin": true, "min_cm": 420.0, "max_cm": 680.0, "rarity": "传说", "price": 260, "color": [0.25, 0.44, 0.64], "fact": "身上布满星空般白点，性格温柔的海洋巨无霸。"},
	{"id": "coelacanth", "name": "腔棘鱼（活化石）", "en": "Coelacanth", "times": ["night"], "time_txt": "深夜限定 (21-04点)", "shadow": "特大", "has_fin": false, "min_cm": 120.0, "max_cm": 175.0, "rarity": "传说", "price": 300, "color": [0.20, 0.35, 0.48], "fact": "跨越数亿年的深海活化石，深夜偶遇极为难得。"}
]

static func get_current_period(hour_override: int = -1) -> Dictionary:
	var h := hour_override if hour_override >= 0 else int(Time.get_datetime_dict_from_system()["hour"])
	if h >= 4 and h < 9:
		return {"id": "morning", "name": "清晨 (04:00-08:59)", "hour": h, "sky": Color(0.95, 0.72, 0.56), "sea": Color(0.14, 0.48, 0.65)}
	elif h >= 9 and h < 17:
		return {"id": "day", "name": "白天 (09:00-16:59)", "hour": h, "sky": Color(0.45, 0.78, 0.96), "sea": Color(0.10, 0.52, 0.72)}
	elif h >= 17 and h < 21:
		return {"id": "evening", "name": "黄昏 (17:00-20:59)", "hour": h, "sky": Color(0.92, 0.48, 0.36), "sea": Color(0.14, 0.32, 0.52)}
	else:
		return {"id": "night", "name": "深夜 (21:00-03:59)", "hour": h, "sky": Color(0.06, 0.10, 0.20), "sea": Color(0.04, 0.16, 0.30)}

static func get_species_for_period(period_id: String) -> Array:
	var res: Array = []
	for sp in SPECIES:
		if (sp["times"] as Array).has(period_id):
			res.append(sp)
	return res

static func find_by_id(sp_id: String) -> Dictionary:
	for sp in SPECIES:
		if sp["id"] == sp_id:
			return sp
	return {}
