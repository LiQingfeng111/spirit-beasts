## 全局数据库：从 monsters.json / moves.json / types.json 加载宝可梦数据
extends Node

const TYPE_CN_TO_EN := {
	"一般": "normal", "普通": "normal", "火": "fire", "水": "water", "电": "electric",
	"草": "grass", "冰": "ice", "格斗": "fighting", "毒": "poison", "地面": "ground",
	"飞行": "flying", "超能力": "psychic", "虫": "bug", "岩石": "rock", "幽灵": "ghost",
	"龙": "dragon", "恶": "dark", "钢": "steel", "妖精": "fairy",
}

const TYPE_EN_TO_CN := {
	"normal": "一般", "fire": "火", "water": "水", "electric": "电", "grass": "草",
	"ice": "冰", "fighting": "格斗", "poison": "毒", "ground": "地面", "flying": "飞行",
	"psychic": "超能力", "bug": "虫", "rock": "岩石", "ghost": "幽灵", "dragon": "龙",
	"dark": "恶", "steel": "钢", "fairy": "妖精",
}

var moves: Dictionary = {}
var species: Dictionary = {}
var dex_order: PackedStringArray = []
var map_index: Dictionary = {}
var map_names: Dictionary = {}  # map_id -> 中文名
## 属性克制表 element -> (def_element -> multiplier)
var type_chart: Dictionary = {}
var _tex_cache: Dictionary = {}

func _ready() -> void:
	_load_type_chart()
	_register_moves()
	_register_species()
	_load_map_index()
	var _map_n := 0
	if map_index.has("maps") and typeof(map_index["maps"]) == TYPE_ARRAY:
		_map_n = (map_index["maps"] as Array).size()
	else:
		_map_n = map_index.size()
	print("[DataDB] 技能 %d / 种族 %d / 地图 %d" % [moves.size(), species.size(), _map_n])

func get_move(id: String) -> MoveData:
	return moves.get(id)

func get_species(id: String) -> SpeciesData:
	var s: SpeciesData = species.get(id)
	if s:
		s.ensure_textures()
	return s

func all_species_ids() -> PackedStringArray:
	return dex_order

func get_map_path(map_id: String) -> String:
	return "res://data/maps/%s.json" % map_id

func _load_map_index() -> void:
	map_names.clear()
	var p := "res://data/maps/index.json"
	if FileAccess.file_exists(p):
		var f := FileAccess.open(p, FileAccess.READ)
		var data = JSON.parse_string(f.get_as_text())
		if typeof(data) == TYPE_DICTIONARY:
			map_index = data
	# 扫描全部地图 JSON，建立 id→中文名
	var dir := DirAccess.open("res://data/maps")
	if dir:
		dir.list_dir_begin()
		var fn := dir.get_next()
		while fn != "":
			if fn.ends_with(".json") and fn != "index.json":
				var mid := fn.trim_suffix(".json")
				var fp := "res://data/maps/%s" % fn
				var ff := FileAccess.open(fp, FileAccess.READ)
				if ff:
					var raw = JSON.parse_string(ff.get_as_text())
					ff.close()
					if typeof(raw) == TYPE_DICTIONARY:
						var nm := str(raw.get("name", mid)).strip_edges()
						map_names[mid] = nm if nm != "" else mid
			fn = dir.get_next()

func _safe_int_default(v, fallback: int) -> int:
	if v == null:
		return fallback
	var n := _safe_int(v)
	return n if str(v) != "" else fallback

func _safe_int(v) -> int:
	if v == null:
		return 0
	var tv := typeof(v)
	if tv == TYPE_INT:
		return int(v)
	if tv == TYPE_FLOAT:
		return int(v)
	if tv == TYPE_BOOL:
		return 1 if v else 0
	if tv == TYPE_STRING:
		var s := str(v).strip_edges()
		if s.is_valid_int():
			return int(s)
		if s.is_valid_float():
			return int(float(s))
		return 0
	return 0

func _normalize_type(t: String) -> String:
	var s := t.strip_edges()
	if TYPE_CN_TO_EN.has(s):
		return TYPE_CN_TO_EN[s]
	if TYPE_EN_TO_CN.has(s.to_lower()):
		return s.to_lower()
	return s.to_lower() if s != "" else "normal"

func _load_type_chart() -> void:
	type_chart.clear()
	var p := "res://data/types.json"
	if not FileAccess.file_exists(p):
		_fallback_type_chart()
		return
	var f := FileAccess.open(p, FileAccess.READ)
	var data = JSON.parse_string(f.get_as_text())
	if typeof(data) != TYPE_DICTIONARY:
		_fallback_type_chart()
		return
	var chart: Dictionary = data.get("chart", {})
	for atk_cn in chart.keys():
		var atk_en := _normalize_type(str(atk_cn))
		var row_out: Dictionary = {}
		var row: Dictionary = chart[atk_cn]
		for def_cn in row.keys():
			row_out[_normalize_type(str(def_cn))] = float(row[def_cn])
		type_chart[atk_en] = row_out

func _fallback_type_chart() -> void:
	type_chart = {
		"fire": {"grass": 2.0, "water": 0.5, "fire": 0.5, "ice": 2.0, "bug": 2.0, "steel": 2.0, "rock": 0.5, "dragon": 0.5},
		"water": {"fire": 2.0, "grass": 0.5, "water": 0.5, "ground": 2.0, "rock": 2.0, "dragon": 0.5},
		"grass": {"water": 2.0, "fire": 0.5, "grass": 0.5, "poison": 0.5, "flying": 0.5, "bug": 0.5, "dragon": 0.5, "steel": 0.5, "ground": 2.0, "rock": 2.0},
	}

func _register_moves() -> void:
	moves.clear()
	var p := "res://data/moves.json"
	if not FileAccess.file_exists(p):
		_add_move("tackle", "撞击", "normal", 40, 100, 35, 0, "用身体撞过去。")
		return
	var f := FileAccess.open(p, FileAccess.READ)
	var data = JSON.parse_string(f.get_as_text())
	if typeof(data) != TYPE_DICTIONARY:
		return
	var root: Dictionary = data.get("moves", data)
	for mid in root.keys():
		var raw: Dictionary = root[mid]
		var cat_s := str(raw.get("category", "physical")).to_lower()
		var cat := 0
		if cat_s == "special":
			cat = 1
		elif cat_s == "status":
			cat = 2
		var name_cn := str(raw.get("name", mid))
		if name_cn == "" or name_cn == str(raw.get("name_en", "")):
			name_cn = str(raw.get("name_cn", raw.get("name_en", mid)))
		_add_move(
			str(raw.get("id", mid)),
			name_cn,
			_normalize_type(str(raw.get("type", "normal"))),
			_safe_int(raw.get("power", 0)),
			_safe_int_default(raw.get("accuracy", 100), 100),
			maxi(1, _safe_int(raw.get("pp", 20))),
			cat,
			str(raw.get("desc", name_cn))
		)
	# 保底
	if not moves.has("tackle"):
		_add_move("tackle", "撞击", "normal", 40, 100, 35, 0, "用身体撞过去。")

func _add_move(id: String, name_: String, element: String, power: int, accuracy: int, pp: int, category: int, desc: String) -> void:
	var m := MoveData.new()
	m.id = id
	m.display_name = name_
	m.element = element
	m.power = power
	m.accuracy = accuracy if accuracy > 0 else 100
	m.max_pp = pp if pp > 0 else 20
	m.category = category
	m.description = desc
	moves[id] = m

func _register_species() -> void:
	species.clear()
	dex_order = PackedStringArray()
	var p := "res://data/monsters.json"
	if not FileAccess.file_exists(p):
		push_error("缺少 res://data/monsters.json")
		return
	var f := FileAccess.open(p, FileAccess.READ)
	var data = JSON.parse_string(f.get_as_text())
	if typeof(data) != TYPE_DICTIONARY:
		push_error("monsters.json 解析失败")
		return
	var root: Dictionary = data.get("monsters", data)
	# 先收集，再按 dex/sprite 排序
	var tmp: Array = []
	for sid in root.keys():
		var raw: Dictionary = root[sid]
		tmp.append(raw)
	tmp.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var da := _safe_int(a.get("dex_num", a.get("sprite_id", 0)))
		var db := _safe_int(b.get("dex_num", b.get("sprite_id", 0)))
		if da == db:
			return str(a.get("id", "")) < str(b.get("id", ""))
		return da < db
	)
	for raw in tmp:
		_add_species_from_dict(raw)

func _add_species_from_dict(raw: Dictionary) -> void:
	var s := SpeciesData.new()
	s.id = str(raw.get("id", ""))
	if s.id == "":
		return
	# 默认只收录「宝可梦」宇宙（对应 sprites/pokemon 图集）
	var uni := str(raw.get("universe", "宝可梦"))
	if uni != "" and uni != "宝可梦":
		return
	s.display_name = str(raw.get("name", raw.get("name_cn", s.id)))
	# 个别形态名修正 / 避免英文 id 漏出
	s.display_name = species_cn(s.id, s.display_name)
	var types_raw = raw.get("types", [])
	var types: Array = []
	if typeof(types_raw) == TYPE_ARRAY or typeof(types_raw) == TYPE_PACKED_STRING_ARRAY:
		for tt in types_raw:
			types.append(str(tt))
	if types.is_empty():
		types.append("一般")
	s.element = _normalize_type(str(types[0]))
	if types.size() > 1:
		s.element2 = _normalize_type(str(types[1]))
	var base_raw = raw.get("base", raw.get("base_stats", {}))
	var base: Dictionary = base_raw if typeof(base_raw) == TYPE_DICTIONARY else {}
	s.base_hp = int(base.get("hp", 40))
	s.base_atk = int(base.get("atk", 40))
	s.base_def = int(base.get("def", 40))
	s.base_spa = int(base.get("spa", 40))
	s.base_spd = int(base.get("spd", 40))
	s.base_spe = int(base.get("spe", 40))
	var cr = raw.get("catch_rate", 45)
	# 官方捕获率 0-255 → 游戏用 0-1
	if typeof(cr) == TYPE_FLOAT and float(cr) <= 1.0:
		s.catch_rate = float(cr)
	else:
		s.catch_rate = clampf(float(cr) / 255.0, 0.03, 0.95)
	s.exp_yield = int(raw.get("exp_yield", 60))
	s.description = str(raw.get("desc", raw.get("description", "%s。" % s.display_name)))
	s.region = str(raw.get("region", ""))
	s.category = str(raw.get("category", ""))
	s.is_legendary = bool(raw.get("legendary", raw.get("is_legendary", false)))
	var sid_raw = raw.get("sprite_id", raw.get("dex_num", 0))
	if typeof(sid_raw) == TYPE_STRING:
		var ss := str(sid_raw)
		if ss.is_valid_int():
			s.sprite_id = int(ss)
		else:
			s.sprite_id = 0
	else:
		s.sprite_id = int(sid_raw)
	var dn_raw = raw.get("dex_num", s.sprite_id)
	if typeof(dn_raw) == TYPE_STRING and str(dn_raw).is_valid_int():
		s.dex_num = int(dn_raw)
	elif typeof(dn_raw) == TYPE_INT or typeof(dn_raw) == TYPE_FLOAT:
		s.dex_num = int(dn_raw)
	else:
		s.dex_num = s.sprite_id
	# 进化
	# 进化（支持多路径 + 道具/交换/亲密度）
	s.evolutions = []
	var evo_arr = raw.get("evolutions", null)
	if typeof(evo_arr) == TYPE_ARRAY:
		for e in evo_arr:
			if typeof(e) != TYPE_DICTIONARY:
				continue
			s.evolutions.append({
				"to": str(e.get("to", "")),
				"method": str(e.get("method", "level")),
				"level": int(e.get("level", 0)),
				"item": str(e.get("item", "")),
				"note": str(e.get("note", "")),
			})
	var evo = raw.get("evolve", null)
	if typeof(evo) == TYPE_DICTIONARY and evo != null:
		s.evolve_to = str(evo.get("to", evo.get("to_id", "")))
		s.evolve_level = int(evo.get("level", 0))
		if evo.has("method"):
			s.evolve_method = str(evo.get("method"))
		elif s.evolve_level > 0:
			s.evolve_method = "level"
		else:
			s.evolve_method = ""
		s.evolve_item = str(evo.get("item", ""))
		if s.evolve_to == "" and evo.has("to_num"):
			s.evolve_to = str(evo.get("to_num"))
		if s.evolutions.is_empty() and s.evolve_to != "":
			s.evolutions.append({
				"to": s.evolve_to,
				"method": s.evolve_method if s.evolve_method != "" else "level",
				"level": s.evolve_level,
				"item": s.evolve_item,
				"note": "",
			})
	elif not s.evolutions.is_empty():
		var prim = s.evolutions[0]
		for e2 in s.evolutions:
			if str(e2.get("method", "")) == "level" and int(e2.get("level", 0)) > 0:
				prim = e2
				break
		s.evolve_to = str(prim.get("to", ""))
		s.evolve_level = int(prim.get("level", 0))
		s.evolve_method = str(prim.get("method", ""))
		s.evolve_item = str(prim.get("item", ""))
	# 技能表
	var ls = raw.get("learnset", raw.get("learnset_level", {}))
	var learn: Dictionary = {}
	var flat_moves: Array = []
	if typeof(ls) == TYPE_DICTIONARY:
		for k in ls.keys():
			var arr: Array = []
			var v = ls[k]
			if typeof(v) == TYPE_ARRAY:
				for mid in v:
					arr.append(str(mid))
					flat_moves.append(str(mid))
			learn[str(k)] = arr
	elif typeof(ls) == TYPE_ARRAY:
		# [{level, move_id}, ...]
		for item in ls:
			if typeof(item) != TYPE_DICTIONARY:
				continue
			var lv := str(int(item.get("level", 1)))
			var mid := str(item.get("move_id", item.get("move", "")))
			if mid == "":
				continue
			if not learn.has(lv):
				learn[lv] = []
			learn[lv].append(mid)
			flat_moves.append(mid)
	s.learnset = learn
	# 兼容旧字段：取前 4 个有定义的技能
	var uniq: PackedStringArray = PackedStringArray()
	for mid in flat_moves:
		if uniq.has(mid):
			continue
		if moves.has(mid):
			uniq.append(mid)
		if uniq.size() >= 4:
			break
	if uniq.is_empty():
		uniq.append("tackle")
	s.move_ids = uniq
	species[s.id] = s
	dex_order.append(s.id)

func load_poke_texture(kind: String, sprite_id: int, species_key: String = "") -> Texture2D:
	if sprite_id <= 0 and species_key == "":
		return null
	var key := "%s:%d:%s" % [kind, sprite_id, species_key]
	if _tex_cache.has(key):
		return _tex_cache[key]
	var candidates: Array = []
	# front/art：高清优先；back：只从 back 目录取，绝不混入正面
	if kind == "front" or kind == "battle" or kind == "art":
		if species_key != "":
			candidates.append("res://assets/sprites/pokemon/art/%s.png" % species_key)
			candidates.append("res://assets/sprites/pokemon/front/%s_full.png" % species_key)
			candidates.append("res://assets/sprites/pokemon/front/%s.png" % species_key)
		if sprite_id > 0:
			candidates.append("res://assets/sprites/pokemon/art/%d.png" % sprite_id)
			candidates.append("res://assets/sprites/pokemon/front/%d_full.png" % sprite_id)
			candidates.append("res://assets/sprites/pokemon/front/%d.png" % sprite_id)
	elif kind == "back":
		if species_key != "":
			candidates.append("res://assets/sprites/pokemon/back/%s_full.png" % species_key)
			candidates.append("res://assets/sprites/pokemon/back/%s.png" % species_key)
			candidates.append("res://assets/sprites/pokemon/back/back_%s.png" % species_key)
		if sprite_id > 0:
			candidates.append("res://assets/sprites/pokemon/back/%d_full.png" % sprite_id)
			candidates.append("res://assets/sprites/pokemon/back/%d.png" % sprite_id)
			candidates.append("res://assets/sprites/pokemon/back/back_%d.png" % sprite_id)
	elif kind == "icon":
		if species_key != "":
			candidates.append("res://assets/sprites/pokemon/icon/%s.png" % species_key)
			candidates.append("res://assets/sprites/pokemon/front/%s.png" % species_key)
		if sprite_id > 0:
			candidates.append("res://assets/sprites/pokemon/icon/%d.png" % sprite_id)
			candidates.append("res://assets/sprites/pokemon/front/%d.png" % sprite_id)
	var tex: Texture2D = null
	for path in candidates:
		if str(path) == "":
			continue
		tex = _load_texture_file(str(path))
		if tex:
			break
	_tex_cache[key] = tex
	return tex






func is_hd_texture(tex: Texture2D) -> bool:
	if tex == null:
		return false
	var w := tex.get_width()
	var h := tex.get_height()
	return w >= 160 or h >= 160


func load_poke_texture_dark(kind: String, sprite_id: int, species_key: String = "") -> Texture2D:
	var key := "dark:%s:%d:%s" % [kind, sprite_id, species_key]
	if _tex_cache.has(key):
		return _tex_cache[key]
	var base := load_poke_texture(kind, sprite_id, species_key)
	if base == null:
		_tex_cache[key] = null
		return null
	var img: Image = base.get_image()
	if img == null:
		_tex_cache[key] = base
		return base
	img = img.duplicate()
	# 快速压暗：降亮度/饱和，偏蓝紫剪影
	img.adjust_bcs(0.22, 0.15, -0.85)
	var tex := ImageTexture.create_from_image(img)
	_tex_cache[key] = tex
	return tex

func _load_texture_file(res_path: String) -> Texture2D:
	## Android/导出包：优先 ResourceLoader（PCK 内已导入资源）
	## 编辑器：可 Image 直读磁盘；移动端没有工程目录绝对路径
	if res_path == "":
		return null
	if ResourceLoader.exists(res_path):
		var res = ResourceLoader.load(res_path)
		if res is Texture2D:
			return res
	# 从 res:// 或 user:// 用 FileAccess 读原始字节（兼容未导入/PCK 内 png）
	if FileAccess.file_exists(res_path):
		var f := FileAccess.open(res_path, FileAccess.READ)
		if f:
			var buf := f.get_buffer(f.get_length())
			f.close()
			var img := Image.new()
			var err := img.load_png_from_buffer(buf)
			if err != OK:
				err = img.load_jpg_from_buffer(buf)
			if err != OK:
				err = img.load_webp_from_buffer(buf)
			if err == OK and img and not img.is_empty():
				return ImageTexture.create_from_image(img)
	# 编辑器/桌面：绝对路径直读
	var abs_path := ProjectSettings.globalize_path(res_path)
	if abs_path != res_path and FileAccess.file_exists(abs_path):
		var img2 := Image.load_from_file(abs_path)
		if img2 and not img2.is_empty():
			return ImageTexture.create_from_image(img2)
	return null

func element_multiplier(atk_el: String, def_el: String) -> float:
	var a := _normalize_type(atk_el)
	var d := _normalize_type(def_el)
	if type_chart.has(a):
		var row: Dictionary = type_chart[a]
		if row.has(d):
			return float(row[d])
	# 简化兜底
	if a == d:
		return 1.0
	if a == "fire" and d == "grass":
		return 2.0
	if a == "grass" and d == "water":
		return 2.0
	if a == "water" and d == "fire":
		return 2.0
	if a == "fire" and d == "water":
		return 0.5
	if a == "water" and d == "grass":
		return 0.5
	if a == "grass" and d == "fire":
		return 0.5
	return 1.0

func element_multiplier_vs_species(atk_el: String, sp: SpeciesData) -> float:
	if sp == null:
		return 1.0
	var m := element_multiplier(atk_el, sp.element)
	if sp.element2 != "":
		m *= element_multiplier(atk_el, sp.element2)
	return m

func element_cn(el: String) -> String:
	var e := _normalize_type(el)
	if TYPE_EN_TO_CN.has(e):
		return TYPE_EN_TO_CN[e]
	return el

const EVO_ITEM_CN := {
	"thunder_stone": "雷之石",
	"water_stone": "水之石",
	"fire_stone": "火之石",
	"leaf_stone": "叶之石",
	"moon_stone": "月之石",
	"sun_stone": "日之石",
	"shiny_stone": "光之石",
	"dusk_stone": "暗之石",
	"dawn_stone": "觉醒之石",
	"ice_stone": "冰之石",
	"oval_stone": "浑圆之石",
	"kings_rock": "王者之证",
	"metal_coat": "金属膜",
	"dragon_scale": "龙之鳞片",
	"up_grade": "升级数据",
	"dubious_disc": "可疑补丁",
	"protector": "护具",
	"electirizer": "电力增强器",
	"magmarizer": "熔岩增强器",
	"reaper_cloth": "灵界之布",
	"prism_scale": "美丽鳞片",
	"sachet": "香袋",
	"whipped_dream": "泡沫奶油",
	"linking_cord": "联系绳",
	"friendship_ribbon": "友谊丝带",
}

func is_evo_item(id: String) -> bool:
	return EVO_ITEM_CN.has(id)

func is_level_item(id: String) -> bool:
	return id in [
		"level_stone", "level_stone_m", "level_stone_l",
		"exp_candy_s", "exp_candy_m", "exp_candy_l", "rare_candy",
	]

func is_heal_item(id: String) -> bool:
	return id in [
		"potion", "super_potion", "hyper_potion", "max_potion",
		"full_heal", "full_restore", "revive", "max_revive",
		"antidote", "awakening", "burn_heal", "ice_heal", "paralyze_heal",
	]

func is_ball_item(id: String) -> bool:
	if id in ["spirit_ball", "poke_ball", "pokeball", "great_ball", "ultra_ball", "master_ball"]:
		return true
	return id.ends_with("_ball") or (id.ends_with("ball") and id != "ball")


func item_category_cn(id: String) -> String:
	if is_ball_item(id):
		return "分类：捕捉球"
	if is_heal_item(id):
		return "分类：回复 / 状态药"
	if is_level_item(id):
		return "分类：升级 / 经验"
	if is_evo_item(id):
		return "分类：进化道具"
	if id == "repel":
		return "分类：野外辅助"
	if id == "escape_rope":
		return "分类：逃脱道具"
	return "分类：一般道具"


func species_cn(id: String, fallback: String = "") -> String:
	var overrides := {
		"ultra_necrozma": "究极奈克洛兹玛",
		"necrozma_ultra": "究极奈克洛兹玛",
		"necrozma_dusk": "奈克洛兹玛（黄昏之鬃）",
		"necrozma_dawn": "奈克洛兹玛（拂晓之翼）",
		"arceus": "阿尔宙斯",
		"eternatus": "无极汰那",
		"rayquaza": "裂空座",
		"mega_rayquaza": "超级裂空座",
	}
	if overrides.has(id):
		return str(overrides[id])
	var fb := fallback if fallback != "" else id
	# 若名字几乎等于英文 id，尽量可读
	if fb == id or fb.to_lower() == id.to_lower():
		var sp2: SpeciesData = species.get(id)
		if sp2 and sp2.display_name != "" and sp2.display_name != id:
			return sp2.display_name
	return fb

func map_cn(map_id: String) -> String:
	if map_id == "":
		return "未知地区"
	if map_names.has(map_id):
		return str(map_names[map_id])
	# 懒加载单张
	var path := "res://data/maps/%s.json" % map_id
	if FileAccess.file_exists(path):
		var f := FileAccess.open(path, FileAccess.READ)
		var raw = JSON.parse_string(f.get_as_text())
		if typeof(raw) == TYPE_DICTIONARY:
			var nm := str(raw.get("name", map_id)).strip_edges()
			map_names[map_id] = nm if nm != "" else map_id
			return str(map_names[map_id])
	return _humanize_id(map_id)

func badge_cn(badge: String) -> String:
	var b := badge.strip_edges()
	if b == "":
		return "徽章"
	# 已是中文则原样
	for ch in b:
		if int(ch.unicode_at(0)) > 127:
			return b
	var table := {
		"boulder": "灰色徽章", "cascade": "蓝色徽章", "thunder": "橙色徽章",
		"rainbow": "彩虹徽章", "soul": "粉红徽章", "marsh": "金黄徽章",
		"volcano": "深红徽章", "earth": "绿色徽章", "fire": "火焰徽章",
		"rock": "岩石徽章", "water": "水流徽章", "grass": "碧绿徽章",
		"electric": "雷电徽章", "ice": "冰霜徽章", "dragon": "龙之徽章",
		"dark": "暗黑徽章", "fairy": "妖精徽章", "steel": "钢铁徽章",
		"champ": "冠军之证", "arena": "竞技通行证",
	}
	var key := b.to_lower()
	if table.has(key):
		return str(table[key])
	return _humanize_id(b) + "徽章"

func move_category_cn(cat: int) -> String:
	match cat:
		0:
			return "物理"
		1:
			return "特殊"
		2:
			return "变化"
		_:
			return "未知"

func item_cn(id: String) -> String:
	if id == "":
		return "未知物品"
	if EVO_ITEM_CN.has(id):
		return str(EVO_ITEM_CN[id])
	match id:
		"spirit_ball", "poke_ball", "pokeball":
			return "精灵球"
		"great_ball":
			return "超级球"
		"ultra_ball":
			return "高级球"
		"master_ball":
			return "大师球"
		"potion":
			return "伤药"
		"super_potion":
			return "好伤药"
		"hyper_potion":
			return "厉害伤药"
		"max_potion":
			return "全满药"
		"full_heal":
			return "万灵药"
		"full_restore":
			return "全复药"
		"revive":
			return "活力碎片"
		"max_revive":
			return "活力块"
		"antidote":
			return "解毒药"
		"awakening":
			return "解眠药"
		"burn_heal":
			return "灼伤药"
		"ice_heal":
			return "解冻药"
		"paralyze_heal":
			return "解麻药"
		"level_stone":
			return "升级石"
		"level_stone_m":
			return "中级升级石"
		"level_stone_l":
			return "高级升级石"
		"exp_candy_s":
			return "经验糖S"
		"exp_candy_m":
			return "经验糖M"
		"exp_candy_l":
			return "经验糖L"
		"rare_candy":
			return "神奇糖果"
		"repel":
			return "除虫喷雾"
		"escape_rope":
			return "离洞绳"
		_:
			return _humanize_id(id)

func item_desc(id: String) -> String:
	## 道具用途说明（背包 / 战斗背包右侧详情）
	if is_evo_item(id):
		var nm := item_cn(id)
		var table := {
			"thunder_stone": "雷之石：让小磁怪、皮卡丘、伊布等以雷石进化的宝可梦进化。",
			"fire_stone": "火之石：让狐妖、伊布等以火石进化的宝可梦进化。",
			"water_stone": "水之石：让凯西系列外的水石进化宝可梦（如角金鱼、伊布）进化。",
			"leaf_stone": "叶之石：让臭臭花、耿鬼线外的叶石宝可梦进化。",
			"moon_stone": "月之石：让皮皮、胖丁、尼多朗/兰等月石宝可梦进化。",
			"sun_stone": "日之石：让向日种子、伊布（太阳伊布）等进化。",
			"shiny_stone": "光之石：让托戈德、长耳兔等光石宝可梦进化。",
			"dusk_stone": "暗之石：让迷唇娃、多龙梅西亚等暗石宝可梦进化。",
			"dawn_stone": "觉醒之石：让雄性结草儿、雌性优雷托等进化。",
			"ice_stone": "冰之石：让无鼻子、伊布（冰伊布）等进化。",
			"linking_cord": "联系绳：通讯/交换进化用（本作为进化道具直接使用）。",
			"friendship_ribbon": "亲密缎带：提升亲密度触发的进化（本作为进化道具）。",
			"kings_rock": "王者之证：让大葱鸭、大食花等持有进化。",
			"metal_coat": "金属膜：让大钢蛇、巨钳螳螂等进化。",
			"dragon_scale": "龙之鳞片：让海星星等进化。",
			"oval_stone": "浑圆之石：让小福蛋进化。",
			"up_grade": "升级数据：让3D龙进化为多边兽Ⅱ。",
			"dubious_disc": "可疑补丁：让多边兽Ⅱ进化为多边兽Z。",
			"protector": "护具：让喇喇叭进化。",
			"electirizer": "电力增幅器：让电击兽进化。",
			"magmarizer": "熔岩增幅器：让鸭嘴火兽进化。",
			"reaper_cloth": "灵界之布：让诅咒娃娃进化。",
			"prism_scale": "美丽鳞片：让丑丑鱼进化。",
			"sachet": "香袋：让粉香香进化。",
			"whipped_dream": "粘粘奶糖：让双倍多多冰进化。",
		}
		if table.has(id):
			return str(table[id])
		return "%s：对满足条件的宝可梦使用可触发进化。在背包选中目标后点「使用」。" % nm
	if is_level_item(id):
		match id:
			"level_stone":
				return "升级石：立刻提升 1 级（上限 120），并小幅增加该宝可梦的成长属性。"
			"level_stone_m":
				return "中级升级石：立刻提升 3 级，并增加成长属性。适合快速培养。"
			"level_stone_l":
				return "高级升级石：立刻提升 5 级，并增加较多成长属性。"
			"exp_candy_s":
				return "经验糖S：喂给宝可梦获得大约 1 级的经验。"
			"exp_candy_m":
				return "经验糖M：喂给宝可梦获得大约 2 级的经验。"
			"exp_candy_l":
				return "经验糖L：喂给宝可梦获得大约 4 级的经验。"
			"rare_candy":
				return "神奇糖果：立刻提升 1 级（经典升级糖果）。"
			_:
				return "升级类道具：在背包中选中宝可梦后使用。"
	match id:
		"potion":
			return "伤药：回复 20 点 HP。在背包或战斗中对未濒死的宝可梦使用。"
		"super_potion":
			return "好伤药：回复 50 点 HP。"
		"hyper_potion":
			return "厉害伤药：回复 120 点 HP。"
		"max_potion":
			return "全满药：HP 全部回复。"
		"full_heal":
			return "万灵药：治愈中毒、麻痹、灼伤、冰冻、睡眠等异常状态。"
		"full_restore":
			return "全复药：HP 全部回复，并治愈所有异常状态。"
		"revive":
			return "活力碎片：让濒死的宝可梦复活，并回复一半 HP。"
		"max_revive":
			return "活力块：让濒死的宝可梦复活，并回复全部 HP。"
		"antidote":
			return "解毒药：解除中毒状态。"
		"awakening":
			return "解眠药：叫醒睡眠中的宝可梦。"
		"burn_heal":
			return "灼伤药：解除灼伤状态。"
		"ice_heal":
			return "解冻药：解除冰冻状态。"
		"paralyze_heal":
			return "解麻药：解除麻痹状态。"
		"spirit_ball", "poke_ball", "pokeball":
			return "精灵球：在野生宝可梦战斗中投掷，尝试捕捉。成功率一般。\n注意：只能在战斗里用，野外背包中仅查看。"
		"great_ball":
			return "超级球：比精灵球更容易捕捉野生宝可梦。仅可在战斗中使用。"
		"ultra_ball":
			return "高级球：捕捉率很高的球，适合对付强力野生宝可梦。仅可在战斗中使用。"
		"master_ball":
			return "大师球：必定捕捉成功的最强之球。非常珍贵，仅可在战斗中使用。"
		"repel":
			return "除虫喷雾：一段时间减少野生遭遇（若玩法启用）。在大地图使用。"
		"escape_rope":
			return "离洞绳：从洞穴/迷宫类地图快速脱出（若玩法启用）。"
		_:
			if is_ball_item(id):
				return "捕捉球：在野生战斗中投掷以捕捉宝可梦。"
			return "旅行道具：%s。" % item_cn(id)


func _humanize_id(id: String) -> String:
	## 英文 id 兜底，尽量给出可读中文，避免界面直接蹦英文
	var s := id.strip_edges()
	if s == "":
		return "未知"
	for ch in s:
		if int(ch.unicode_at(0)) > 127:
			return s
	var key := s.to_lower()
	var table := {
		"hp": "体力", "atk": "攻击", "def": "防御", "spa": "特攻", "spd": "特防", "spe": "速度",
		"attack": "攻击", "defense": "防御", "speed": "速度", "level": "等级", "exp": "经验",
		"move": "技能", "item": "道具", "bag": "背包", "party": "队伍", "box": "仓库",
		"map": "地图", "save": "存档", "load": "读档", "back": "返回", "close": "关闭",
		"confirm": "确认", "cancel": "取消", "fight": "战斗", "run": "逃跑", "catch": "捕捉",
		"switch": "交换", "unknown": "未知", "empty": "空", "none": "无", "all": "全部",
		"normal": "一般", "fire": "火", "water": "水", "grass": "草", "electric": "电",
		"ice": "冰", "fighting": "格斗", "poison": "毒", "ground": "地面", "flying": "飞行",
		"psychic": "超能力", "bug": "虫", "rock": "岩石", "ghost": "幽灵", "dragon": "龙",
		"dark": "恶", "steel": "钢", "fairy": "妖精",
		"physical": "物理", "special": "特殊", "status": "变化",
		"wild": "野生", "trainer": "训练家", "gym": "道馆", "badge": "徽章",
		"champion": "冠军", "route": "道路", "town": "城镇", "forest": "森林",
		"beach": "海滩", "cave": "洞窟", "shop": "商店", "heal": "恢复",
		"professor": "博士", "starter": "初始伙伴", "quest": "任务", "mission": "任务",
		"chapter": "章节", "region": "地区", "objective": "目标", "hint": "提示",
		"progress": "进度", "complete": "完成", "done": "完成", "next": "下一步",
		"previous": "上一步", "page": "页", "search": "搜索", "filter": "筛选",
		"settings": "设置", "options": "选项", "continue": "继续", "new game": "新游戏",
		"inventory": "背包", "pokemon": "宝可梦", "pokémon": "宝可梦",
	}
	if table.has(key):
		return str(table[key])
	# 词段翻译
	var parts := key.replace("-", "_").split("_", false)
	var out: PackedStringArray = []
	for p in parts:
		if table.has(p):
			out.append(str(table[p]))
		elif p.is_valid_int():
			out.append(p)
		else:
			# 仍未知则保留原词，但不再整串英文吓人：首字母大写单词改为原样短词
			out.append(p)
	if out.size() == 1:
		return out[0]
	# 若多数已译则拼接，否则退回空格分隔
	var translated := 0
	for p2 in parts:
		if table.has(p2):
			translated += 1
	if translated > 0:
		return "".join(out)
	return " ".join(out)


func move_cn(move_id: String, fallback: String = "") -> String:
	var md: MoveData = get_move(move_id)
	if md and md.display_name != "":
		return md.display_name
	if fallback != "" and fallback != move_id:
		return fallback
	return _humanize_id(move_id)

