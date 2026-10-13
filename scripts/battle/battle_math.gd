## 伤害与捕获计算
class_name BattleMath
extends RefCounted

static func calc_damage(attacker: MonsterInstance, defender: MonsterInstance, move: MoveData) -> Dictionary:
	var result := {
		"damage": 0,
		"multiplier": 1.0,
		"missed": false,
		"critical": false,
		"text_extra": "",
		"heal_self": 0,
	}
	if move == null:
		return result
	if randi_range(1, 100) > move.accuracy:
		result.missed = true
		return result

	# 回复类：power=0 且名字/id 含 heal/恢复，或固定 heal_leaf
	if move.id == "heal_leaf" or move.id == "recover" or move.id == "soft_boiled" or move.id == "roost" or move.id == "synthesis" or move.id == "moonlight" or move.id == "morning_sun":
		var heal := maxi(1, int(attacker.max_hp / 2.0))
		result.heal_self = heal
		result.damage = 0
		result.text_extra = "恢复了体力！"
		return result

	if move.category == 2 or move.power <= 0:
		result.damage = 5
		result.text_extra = "造成了微弱干扰！"
		return result

	var atk_stat := attacker.atk if move.category == 0 else attacker.spa
	var def_stat := defender.defense if move.category == 0 else defender.spd
	def_stat = maxi(def_stat, 1)

	var base := (((2.0 * attacker.level / 5.0 + 2.0) * move.power * float(atk_stat) / float(def_stat)) / 50.0) + 2.0
	var def_sp: SpeciesData = DataDB.get_species(defender.species_id)
	var mult: float = DataDB.element_multiplier_vs_species(move.element, def_sp)
	result.multiplier = mult

	# STAB
	var atk_sp: SpeciesData = DataDB.get_species(attacker.species_id)
	if atk_sp and (move.element == atk_sp.element or (atk_sp.element2 != "" and move.element == atk_sp.element2)):
		base *= 1.5

	var crit := randf() < 0.0625
	result.critical = crit
	if crit:
		base *= 1.5

	var rand_mod := randf_range(0.85, 1.0)
	var dmg := int(base * mult * rand_mod)
	result.damage = maxi(1, dmg)
	if mult > 1.0:
		result.text_extra = "效果拔群！"
	elif mult == 0.0:
		result.text_extra = "没有效果……"
		result.damage = 0
	elif mult < 1.0:
		result.text_extra = "效果不佳……"
	return result

static func catch_chance(wild: MonsterInstance, balls_bonus: float = 1.0) -> float:
	var sp: SpeciesData = DataDB.get_species(wild.species_id)
	var rate := sp.catch_rate if sp else 0.3
	var hp_factor := 1.0 - (float(wild.current_hp) / float(maxi(wild.max_hp, 1))) * 0.7
	return clampf(rate * balls_bonus * (0.4 + hp_factor), 0.05, 0.95)

static func exp_for_defeat(fainted: MonsterInstance, winner_level: int, is_trainer: bool = false) -> int:
	## 野生/训练家对战经验（带等级差衰减，避免越级碾压刷级或打不动）
	var sp: SpeciesData = DataDB.get_species(fainted.species_id)
	var base_y := 50
	if sp:
		# 种族经验产出；没有则按种族值粗估
		if sp.exp_yield > 0:
			base_y = int(sp.exp_yield)
		else:
			var bst := sp.base_hp + sp.base_atk + sp.base_def + sp.base_spa + sp.base_spd + sp.base_spe
			base_y = clampi(int(bst / 6.0), 35, 220)
	var elv := maxi(1, fainted.level)
	var plv := maxi(1, winner_level)
	# 基础：接近原作 (yield * enemy_lv) / 5
	var amount := (float(base_y) * float(elv)) / 5.0
	# 训练家战 1.5 倍
	if is_trainer:
		amount *= 1.5
	# 等级差：打更高给加成，打低很多则衰减（成长曲线核心）
	var diff := elv - plv
	var scale := 1.0
	if diff >= 5:
		scale = 1.35
	elif diff >= 2:
		scale = 1.15
	elif diff >= -2:
		scale = 1.0
	elif diff >= -5:
		scale = 0.7
	elif diff >= -10:
		scale = 0.4
	else:
		scale = 0.2
	amount *= scale
	# 保底与封顶，避免一战连升过多或白打
	var need_guess := maxi(20, plv * plv)  # 约等于升一级需求的粗估下界
	amount = clampf(amount, 8.0, float(need_guess) * 1.8)
	return maxi(1, int(round(amount)))


static func exp_share_amounts(total: int, fighter_count: int = 1) -> Dictionary:
	## 出战宠拿主份，其余未濒死队友拿分享份
	var main_r := 1.0
	var share_r := 0.5
	return {"main": maxi(1, int(total * main_r)), "share": maxi(1, int(total * share_r))}
