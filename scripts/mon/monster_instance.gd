## 个体实例
class_name MonsterInstance
extends RefCounted

var species_id: String = ""
var nickname: String = ""
var level: int = 5
var exp: int = 0
var current_hp: int = 1
var max_hp: int = 1
var atk: int = 1
var defense: int = 1
var spa: int = 1
var spd: int = 1
var spe: int = 1
var moves: Array = []
## 待学习技能队列（技能位已满时等待玩家选择替换/放弃）
var pending_moves: Array = []
# 成长值：升级时按种族值倾向增长，影响最终能力（有上限，差距温和）
var growth_hp: int = 0
var growth_atk: int = 0
var growth_def: int = 0
var growth_spa: int = 0
var growth_spd: int = 0
var growth_spe: int = 0
const MAX_LEVEL: int = 120
const GROWTH_CAP: int = 100

func _init(sid: String = "", lv: int = 5) -> void:
	if sid != "":
		setup(sid, lv)

func setup(sid: String, lv: int = 5) -> void:
	species_id = sid
	level = clampi(lv, 1, MAX_LEVEL)
	exp = 0
	var sp: SpeciesData = DataDB.get_species(species_id)
	if sp == null:
		push_error("未知种族: %s" % species_id)
		return
	nickname = sp.display_name
	# 按当前等级补齐成长（野生/赠送高等级时也合理）
	_seed_growth_to_level(sp, level)
	_recalc_stats(sp)
	current_hp = max_hp
	_build_moves(sp)

## 种族值 -> 每级成长增量（1~3，差距不大）
static func growth_gain_from_base(base_stat: int) -> int:
	if base_stat >= 100:
		return 3
	if base_stat >= 70:
		return 2
	if base_stat >= 45:
		return 1
	return 1

func _seed_growth_to_level(sp: SpeciesData, lv: int) -> void:
	# 从 0 成长推到 lv（每升 1 级加一次）
	growth_hp = 0
	growth_atk = 0
	growth_def = 0
	growth_spa = 0
	growth_spd = 0
	growth_spe = 0
	if sp == null:
		return
	var steps := maxi(0, lv - 1)
	for _i in steps:
		_apply_one_growth(sp)

func _apply_one_growth(sp: SpeciesData) -> void:
	if sp == null:
		return
	growth_hp = mini(GROWTH_CAP, growth_hp + growth_gain_from_base(sp.base_hp))
	growth_atk = mini(GROWTH_CAP, growth_atk + growth_gain_from_base(sp.base_atk))
	growth_def = mini(GROWTH_CAP, growth_def + growth_gain_from_base(sp.base_def))
	growth_spa = mini(GROWTH_CAP, growth_spa + growth_gain_from_base(sp.base_spa))
	growth_spd = mini(GROWTH_CAP, growth_spd + growth_gain_from_base(sp.base_spd))
	growth_spe = mini(GROWTH_CAP, growth_spe + growth_gain_from_base(sp.base_spe))

func _recalc_stats(sp: SpeciesData) -> void:
	# 温和公式：成长值类似小型个体值，满成长也不会数值爆炸
	max_hp = int((sp.base_hp * 2 + growth_hp) * level / 100.0) + level + 10
	atk = int((sp.base_atk * 2 + growth_atk) * level / 100.0) + 5
	defense = int((sp.base_def * 2 + growth_def) * level / 100.0) + 5
	spa = int((sp.base_spa * 2 + growth_spa) * level / 100.0) + 5
	spd = int((sp.base_spd * 2 + growth_spd) * level / 100.0) + 5
	spe = int((sp.base_spe * 2 + growth_spe) * level / 100.0) + 5

func _build_moves(sp: SpeciesData) -> void:
	moves.clear()
	var picked: Array = []
	if sp.learnset.size() > 0:
		var levels: Array = sp.learnset.keys()
		levels.sort_custom(func(a, b) -> bool: return int(str(a)) < int(str(b)))
		var chronological: Array = []
		for lv_key in levels:
			if int(str(lv_key)) > level:
				continue
			var arr = sp.learnset[lv_key]
			if typeof(arr) != TYPE_ARRAY:
				continue
			for mid in arr:
				chronological.append(str(mid))
		# 从高等级往回取 4 个不重复且有数据的技能
		for i in range(chronological.size() - 1, -1, -1):
			var mid := str(chronological[i])
			if mid in picked:
				continue
			if DataDB.get_move(mid) == null:
				continue
			picked.insert(0, mid)
			if picked.size() >= 4:
				break
	if picked.is_empty():
		var count := mini(4, sp.move_ids.size())
		for i in count:
			var mid2: String = sp.move_ids[i]
			if DataDB.get_move(mid2):
				picked.append(mid2)
	if picked.is_empty() and DataDB.get_move("tackle"):
		picked.append("tackle")
	for mid3 in picked:
		var md: MoveData = DataDB.get_move(mid3)
		if md == null:
			continue
		moves.append({"id": mid3, "pp": md.max_pp, "max_pp": md.max_pp})

func is_fainted() -> bool:
	return current_hp <= 0

func heal_full() -> void:
	current_hp = max_hp
	for m in moves:
		m.pp = m.max_pp

func total_exp_at_level(lv: int) -> int:
	## 中速成长曲线（类似原作 Medium Fast）：到达该等级所需累计经验 = lv^3
	lv = clampi(lv, 1, MAX_LEVEL)
	return lv * lv * lv


func exp_to_next() -> int:
	## 升到下一级还需要的经验
	if level >= MAX_LEVEL:
		return 0
	return total_exp_at_level(level + 1) - total_exp_at_level(level)


func exp_progress() -> float:
	## 0~1，当前级内经验进度（UI 用）
	var need := exp_to_next()
	if need <= 0:
		return 1.0
	return clampf(float(exp) / float(need), 0.0, 1.0)


func gain_exp(amount: int) -> Array:
	var logs: Array = []
	if amount <= 0 or level >= MAX_LEVEL:
		if amount > 0 and level >= MAX_LEVEL:
			logs.append("%s 已经满级了。" % nickname)
		return logs
	exp += amount
	logs.append("%s 获得了 %d 经验！" % [nickname, amount])
	var guard := 0
	while level < MAX_LEVEL and exp >= exp_to_next() and guard < 200:
		guard += 1
		exp -= exp_to_next()
		level += 1
		var sp: SpeciesData = DataDB.get_species(species_id)
		var old_hp := max_hp
		_apply_one_growth(sp)
		_recalc_stats(sp)
		current_hp += max_hp - old_hp
		logs.append("%s 升级了！等级 %d！成长提升！" % [nickname, level])
		_learn_new_moves_on_level(sp, logs)
		var evo_logs := try_evolve()
		for line in evo_logs:
			logs.append(line)
	if level >= MAX_LEVEL:
		exp = 0
	return logs


func _learn_new_moves_on_level(sp: SpeciesData, logs: Array) -> void:
	if sp == null or sp.learnset.is_empty():
		return
	var lv_key := str(level)
	if not sp.learnset.has(lv_key):
		return
	var arr = sp.learnset[lv_key]
	if typeof(arr) != TYPE_ARRAY:
		return
	for mid in arr:
		try_learn_move(str(mid), logs, false)


## 尝试学习技能。满 4 个时进入 pending，不自动覆盖。
func try_learn_move(move_id: String, logs: Array = [], silent: bool = false) -> String:
	var id := move_id.strip_edges()
	if id == "" or DataDB.get_move(id) == null:
		return "invalid"
	if has_move(id):
		return "already"
	if pending_moves.has(id):
		return "queued"
	var md: MoveData = DataDB.get_move(id)
	var name_cn := md.display_name if md else id
	if moves.size() < 4:
		moves.append({"id": id, "pp": md.max_pp, "max_pp": md.max_pp})
		if not silent:
			logs.append("%s 学会了 %s！" % [nickname, name_cn])
		return "learned"
	# 技能已满 → 排队等玩家决定
	pending_moves.append(id)
	if not silent:
		logs.append("%s 想学 %s！（技能已满，请在队伍中选择替换或放弃）" % [nickname, name_cn])
	return "pending"



func _try_learn_all_at_current_level(sp: SpeciesData) -> void:
	if sp == null:
		return
	var dummy: Array = []
	var lv_key := str(level)
	if sp.learnset.has(lv_key):
		var arr = sp.learnset[lv_key]
		if typeof(arr) == TYPE_ARRAY:
			for mid in arr:
				try_learn_move(str(mid), dummy, true)
	# 也把 1 级基础里没有的强力本系招尝试（仅当技能少于 2 时兜底）
	if moves.size() < 2:
		_build_moves(sp)


func has_move(move_id: String) -> bool:
	var id := str(move_id)
	for m in moves:
		if str(m.get("id", "")) == id:
			return true
	return false


func has_pending_moves() -> bool:
	return pending_moves.size() > 0


## 用 new_id 替换第 slot 格（0~3），用于处理 pending
func replace_move_slot(slot: int, new_id: String) -> String:
	if slot < 0 or slot >= moves.size():
		return "无效技能栏"
	if DataDB.get_move(new_id) == null:
		return "未知技能"
	var md: MoveData = DataDB.get_move(new_id)
	var old_id := str(moves[slot].get("id", ""))
	var old_md: MoveData = DataDB.get_move(old_id)
	var old_name := old_md.display_name if old_md else old_id
	moves[slot] = {"id": new_id, "pp": md.max_pp, "max_pp": md.max_pp}
	# 从 pending 移除
	pending_moves.erase(new_id)
	return "%s 忘记了 %s，学会了 %s！" % [nickname, old_name, md.display_name]


func skip_pending_move(move_id: String) -> String:
	var id := str(move_id)
	if not pending_moves.has(id):
		return "没有这项待学技能"
	pending_moves.erase(id)
	var md: MoveData = DataDB.get_move(id)
	var nm := md.display_name if md else id
	return "%s 放弃学习 %s。" % [nickname, nm]


func peek_pending_move() -> String:
	while pending_moves.size() > 0:
		var id := str(pending_moves[0])
		if has_move(id) or DataDB.get_move(id) == null:
			pending_moves.remove_at(0)
			continue
		return id
	return ""


func pop_next_pending_move() -> String:
	return peek_pending_move()


## 当前可展示的技能详情
func move_detail_lines() -> Array:
	var lines: Array = []
	for i in moves.size():
		var mid := str(moves[i].get("id", ""))
		var md: MoveData = DataDB.get_move(mid)
		if md == null:
			lines.append("%d. %s" % [i + 1, mid])
		else:
			lines.append("%d. %s  %s/%s  威力%d  PP %d/%d" % [
				i + 1, md.display_name, DataDB.element_cn(md.element),
				DataDB.move_category_cn(md.category), md.power,
				int(moves[i].get("pp", 0)), int(moves[i].get("max_pp", md.max_pp)),
			])
	return lines


## 接下来若干级会学的技能预览
func upcoming_learnset(max_n: int = 8) -> Array:
	var sp: SpeciesData = DataDB.get_species(species_id)
	var out: Array = []
	if sp == null or sp.learnset.is_empty():
		return out
	var keys: Array = sp.learnset.keys()
	keys.sort_custom(func(a, b) -> bool: return int(str(a)) < int(str(b)))
	for lv_key in keys:
		var lv := int(str(lv_key))
		if lv <= level:
			continue
		var arr = sp.learnset[lv_key]
		if typeof(arr) != TYPE_ARRAY:
			continue
		for mid in arr:
			var id := str(mid)
			if has_move(id):
				continue
			var md: MoveData = DataDB.get_move(id)
			if md == null:
				continue
			out.append({"level": lv, "id": id, "name": md.display_name})
			if out.size() >= max_n:
				return out
	return out



func _evo_list(sp: SpeciesData) -> Array:
	var out: Array = []
	if sp == null:
		return out
	if sp.evolutions is Array and sp.evolutions.size() > 0:
		for e in sp.evolutions:
			if typeof(e) == TYPE_DICTIONARY:
				out.append(e)
	elif sp.evolve_to != "":
		out.append({
			"to": sp.evolve_to,
			"method": sp.evolve_method if sp.evolve_method != "" else "level",
			"level": sp.evolve_level,
			"item": sp.evolve_item,
			"note": "",
		})
	return out

func _apply_evolution(to_id: String) -> Array:
	var logs: Array = []
	var sp: SpeciesData = DataDB.get_species(species_id)
	var nxt: SpeciesData = DataDB.get_species(to_id)
	if nxt == null:
		return logs
	var old_name := nickname
	var keep_custom := sp != null and nickname != sp.display_name
	species_id = nxt.id
	if not keep_custom:
		nickname = nxt.display_name
	var old_hp := max_hp
	_recalc_stats(nxt)
	current_hp += max_hp - old_hp
	# 进化保留已有技能，并尝试学本级图鉴技能
	_try_learn_all_at_current_level(nxt)
	AudioBus.play_sfx("notice")
	AudioBus.play_bgm("evolution")
	logs.append("…… %s 正在变化！" % old_name)
	logs.append("恭喜！进化成了 %s！" % nickname)
	GameState.mark_caught(species_id)
	return logs

## 升级触发：等级进化 / 亲密度（友谊丝带）简化
func try_evolve() -> Array:
	var logs: Array = []
	var sp: SpeciesData = DataDB.get_species(species_id)
	if sp == null:
		return logs
	for e in _evo_list(sp):
		var method := str(e.get("method", "level"))
		var to_id := str(e.get("to", ""))
		if to_id == "" or DataDB.get_species(to_id) == null:
			continue
		if method == "level":
			var need := int(e.get("level", 0))
			if need > 0 and level >= need:
				return _apply_evolution(to_id)
		elif method == "friendship":
			# 自玩简化：背包有友谊丝带且 >=15 级；支持 day/night 备注
			if int(GameState.bag.get("friendship_ribbon", 0)) <= 0 or level < 15:
				continue
			var note := str(e.get("note", ""))
			var hour := int(Time.get_time_dict_from_system().get("hour", 12))
			var is_day := hour >= 6 and hour < 18
			if note == "day" and not is_day:
				continue
			if note == "night" and is_day:
				continue
			return _apply_evolution(to_id)
	return logs

## 使用进化道具 / 联系绳
func try_evolve_with_item(item_id: String) -> Array:
	var logs: Array = []
	var sp: SpeciesData = DataDB.get_species(species_id)
	if sp == null or item_id == "":
		return logs
	for e in _evo_list(sp):
		var method := str(e.get("method", ""))
		var need_item := str(e.get("item", ""))
		var to_id := str(e.get("to", ""))
		if to_id == "" or DataDB.get_species(to_id) == null:
			continue
		if method == "item" and need_item == item_id:
			return _apply_evolution(to_id)
		if method == "trade" and (item_id == "linking_cord" or need_item == item_id):
			# 联系绳代替通讯进化；若进化要求携带道具则必须匹配
			if need_item == "" or need_item == "linking_cord" or need_item == item_id:
				return _apply_evolution(to_id)
		if method == "friendship" and item_id == "friendship_ribbon":
			var note2 := str(e.get("note", ""))
			var hour2 := int(Time.get_time_dict_from_system().get("hour", 12))
			var is_day2 := hour2 >= 6 and hour2 < 18
			if note2 == "day" and not is_day2:
				continue
			if note2 == "night" and is_day2:
				continue
			return _apply_evolution(to_id)
	return logs

func can_use_evo_item(item_id: String) -> bool:
	var sp: SpeciesData = DataDB.get_species(species_id)
	if sp == null:
		return false
	for e in _evo_list(sp):
		var method := str(e.get("method", ""))
		var need_item := str(e.get("item", ""))
		var to_id := str(e.get("to", ""))
		if to_id == "" or DataDB.get_species(to_id) == null:
			continue
		if method == "item" and need_item == item_id:
			return true
		if method == "trade" and (item_id == "linking_cord" or need_item == item_id):
			if need_item == "" or need_item == "linking_cord" or need_item == item_id:
				return true
		if method == "friendship" and item_id == "friendship_ribbon":
			return true
	return false


## 当前是否满足任一进化条件（含背包道具）
func can_evolve_now() -> bool:
	return not get_ready_evolutions().is_empty()

## 返回可立刻执行的进化选项 [{to, method, item, level, label}, ...]
func get_ready_evolutions() -> Array:
	var out: Array = []
	var sp: SpeciesData = DataDB.get_species(species_id)
	if sp == null:
		return out
	for e in _evo_list(sp):
		var to_id := str(e.get("to", ""))
		if to_id == "" or DataDB.get_species(to_id) == null:
			continue
		var method := str(e.get("method", "level"))
		var need_lv := int(e.get("level", 0))
		var need_item := str(e.get("item", ""))
		var nxt: SpeciesData = DataDB.get_species(to_id)
		var nxt_name := nxt.display_name if nxt else to_id
		var ready := false
		var label := ""
		if method == "level":
			if need_lv > 0 and level >= need_lv:
				ready = true
				label = "等级进化 → %s（已达 等级%d）" % [nxt_name, need_lv]
		elif method == "item":
			if need_item != "" and int(GameState.bag.get(need_item, 0)) > 0:
				ready = true
				label = "使用%s → %s" % [DataDB.item_cn(need_item), nxt_name]
		elif method == "trade":
			var use_item := need_item if need_item != "" else "linking_cord"
			if use_item == "":
				use_item = "linking_cord"
			# 通讯进化：联系绳；若需携带道具则背包需有该道具
			if need_item != "" and need_item != "linking_cord":
				if int(GameState.bag.get(need_item, 0)) > 0:
					ready = true
					label = "使用%s → %s" % [DataDB.item_cn(need_item), nxt_name]
			elif int(GameState.bag.get("linking_cord", 0)) > 0:
				ready = true
				label = "使用联系绳 → %s" % nxt_name
		elif method == "friendship":
			if int(GameState.bag.get("friendship_ribbon", 0)) > 0:
				var note := str(e.get("note", ""))
				var hour := int(Time.get_time_dict_from_system().get("hour", 12))
				var is_day := hour >= 6 and hour < 18
				if note == "day" and not is_day:
					continue
				if note == "night" and is_day:
					continue
				ready = true
				label = "友谊丝带 → %s" % nxt_name
		if ready:
			out.append({
				"to": to_id,
				"method": method,
				"item": need_item,
				"level": need_lv,
				"label": label,
			})
	return out

## 一键进化：执行第一个就绪分支，必要时消耗背包道具
func try_evolve_now() -> Array:
	var opts := get_ready_evolutions()
	if opts.is_empty():
		return []
	var e: Dictionary = opts[0]
	var method := str(e.get("method", ""))
	var need_item := str(e.get("item", ""))
	var to_id := str(e.get("to", ""))
	if method == "level":
		return _apply_evolution(to_id)
	if method == "item":
		if need_item == "" or not GameState.use_item(need_item):
			return []
		return _apply_evolution(to_id)
	if method == "trade":
		var pay := need_item if need_item != "" and need_item != "linking_cord" else "linking_cord"
		if not GameState.use_item(pay):
			# 尝试联系绳
			if pay != "linking_cord" or not GameState.use_item("linking_cord"):
				return []
		return _apply_evolution(to_id)
	if method == "friendship":
		if not GameState.use_item("friendship_ribbon"):
			return []
		return _apply_evolution(to_id)
	return []

## 进化条件说明（图鉴/UI 用）
static func evo_list_of(sp: SpeciesData) -> Array:
	var out: Array = []
	if sp == null:
		return out
	if sp.evolutions is Array and sp.evolutions.size() > 0:
		for e in sp.evolutions:
			if typeof(e) == TYPE_DICTIONARY:
				out.append(e)
	elif sp.evolve_to != "":
		out.append({
			"to": sp.evolve_to,
			"method": sp.evolve_method if sp.evolve_method != "" else "level",
			"level": sp.evolve_level,
			"item": sp.evolve_item,
			"note": "",
		})
	return out

static func format_evolution_conditions(sp: SpeciesData) -> String:
	if sp == null:
		return "无"
	var lines: PackedStringArray = []
	var arr: Array = MonsterInstance.evo_list_of(sp)
	if arr.is_empty():
		return "不会再进化"
	for e in arr:
		var to_id := str(e.get("to", ""))
		var nxt: SpeciesData = DataDB.get_species(to_id)
		var nm := nxt.display_name if nxt else to_id
		var method := str(e.get("method", "level"))
		var lv := int(e.get("level", 0))
		var item := str(e.get("item", ""))
		var note := str(e.get("note", ""))
		if method == "level":
			if lv > 0:
				lines.append("· 等级达到 等级%d → %s" % [lv, nm])
			else:
				lines.append("· 升级相关条件 → %s" % nm)
		elif method == "item":
			lines.append("· 使用道具【%s】→ %s" % [DataDB.item_cn(item) if item != "" else "？", nm])
		elif method == "trade":
			if item != "" and item != "linking_cord":
				lines.append("· 通讯进化（携带/使用【%s】或联系绳）→ %s" % [DataDB.item_cn(item), nm])
			else:
				lines.append("· 通讯进化（使用【联系绳】）→ %s" % nm)
		elif method == "friendship":
			var extra := ""
			if note == "day":
				extra = "（白天）"
			elif note == "night":
				extra = "（夜晚）"
			lines.append("· 亲密度进化%s（友谊丝带）→ %s" % [extra, nm])
		else:
			lines.append("· %s → %s" % [method, nm])
	return "\n".join(lines)



## 使用升级石等：直接提升等级（不超过满级）
func force_level_ups(n: int) -> Array:
	var logs: Array = []
	if n <= 0:
		return logs
	var sp: SpeciesData = DataDB.get_species(species_id)
	for _i in n:
		if level >= MAX_LEVEL:
			logs.append("%s 已达满级 等级%d" % [nickname, MAX_LEVEL])
			break
		level += 1
		exp = 0
		var old_hp := max_hp
		_apply_one_growth(sp)
		_recalc_stats(sp)
		current_hp += max_hp - old_hp
		logs.append("%s 升到了 等级%d！" % [nickname, level])
		_learn_new_moves_on_level(sp, logs)
		var evo_logs := try_evolve()
		for line in evo_logs:
			logs.append(line)
	return logs

func try_use_level_item(item_id: String) -> Array:
	match item_id:
		"level_stone":
			return force_level_ups(1)
		"level_stone_m":
			return force_level_ups(3)
		"level_stone_l":
			return force_level_ups(5)
		"exp_candy_s":
			# 约半级～1级
			return gain_exp(maxi(30, int(exp_to_next() * 0.55)))
		"exp_candy_m":
			return gain_exp(maxi(80, int(exp_to_next() * 1.2)))
		"exp_candy_l":
			return gain_exp(maxi(200, int(exp_to_next() * 2.5)))
		"rare_candy":
			return force_level_ups(1)
		_:
			return []

func growth_summary() -> String:
	return "成长 HP%d 攻%d 防%d 特攻%d 特防%d 速%d（上限%d）" % [
		growth_hp, growth_atk, growth_def, growth_spa, growth_spd, growth_spe, GROWTH_CAP
	]

func to_dict() -> Dictionary:
	return {
		"species_id": species_id,
		"nickname": nickname,
		"level": level,
		"exp": exp,
		"current_hp": current_hp,
		"moves": moves.duplicate(true),
		"pending_moves": pending_moves.duplicate(true),
		"growth_hp": growth_hp,
		"growth_atk": growth_atk,
		"growth_def": growth_def,
		"growth_spa": growth_spa,
		"growth_spd": growth_spd,
		"growth_spe": growth_spe,
	}

static func from_dict(d: Dictionary) -> MonsterInstance:
	var m := MonsterInstance.new()
	m.setup(str(d.get("species_id", "")), int(d.get("level", 5)))
	m.nickname = str(d.get("nickname", m.nickname))
	m.exp = int(d.get("exp", 0))
	# 若存档带成长则覆盖种子成长
	if d.has("growth_hp"):
		m.growth_hp = int(d.get("growth_hp", 0))
		m.growth_atk = int(d.get("growth_atk", 0))
		m.growth_def = int(d.get("growth_def", 0))
		m.growth_spa = int(d.get("growth_spa", 0))
		m.growth_spd = int(d.get("growth_spd", 0))
		m.growth_spe = int(d.get("growth_spe", 0))
		var sp2: SpeciesData = DataDB.get_species(m.species_id)
		m._recalc_stats(sp2)
	m.current_hp = clampi(int(d.get("current_hp", m.max_hp)), 0, m.max_hp)
	if d.has("moves"):
		m.moves = d["moves"].duplicate(true)
	if d.has("pending_moves"):
		m.pending_moves = d["pending_moves"].duplicate(true)
	return m
