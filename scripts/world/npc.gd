## 可交互 NPC / 训练家 / 馆主 / 仓库
extends Area2D

func _ready() -> void:
	add_to_group("interactable")

@export var npc_name: String = "路人"
@export var lines: PackedStringArray = ["你好！"]
@export var is_starter_prof: bool = false
@export var is_healer: bool = false
@export var is_gym_leader: bool = false
@export var is_seller: bool = false
@export var is_pc: bool = false
@export var is_trainer: bool = false
@export var trainer_party: Array = []
@export var lines_after: PackedStringArray = []
@export var trainer_flag: String = ""
@export var trainer_badge: String = ""
@export var trainer_money: int = 200
@export var defeated: bool = false

func on_interact(_player: Node) -> void:
	var dlg := get_tree().get_first_node_in_group("dialogue_box")
	if dlg == null:
		return
	AudioBus.play_sfx("notice")

	if is_healer:
		GameState.heal_party()
		GameState.set_flag("talked_nurse", true)
		await dlg.play_lines(["看护员：让你的宝可梦好好休息吧。", "队伍已经全部恢复！"])
		return

	if is_seller:
		if GameState.money >= 150:
			GameState.spend_money(150)
			GameState.add_item("spirit_ball", 5)
			GameState.add_item("potion", 3)
			GameState.add_item("great_ball", 1)
			await dlg.play_lines([
				"商人：补给包 150 文，成交！",
				"灵球+5 高级球+1 伤药+3。余额 %d。" % GameState.money
			])
		else:
			await dlg.play_lines([
				"商人：补给包 150 文。你现在只有 %d 文。" % GameState.money,
				"去草丛战斗或挑战训练家赚钱吧。"
			])
		return

	if is_pc:
		await dlg.play_lines(["宝可梦仓库已打开。", "按 B 或菜单也可管理仓库。"])
		var boxui := get_tree().get_first_node_in_group("box_ui")
		if boxui and boxui.has_method("open_ui"):
			boxui.open_ui()
		return

	if is_starter_prof:
		if GameState.get_flag("got_starter"):
			await dlg.play_lines([
				"博士·青木：图鉴见过 %d，收服 %d。徽章 %d。" % [
					GameState.dex_seen_count(), GameState.dex_caught_count(), GameState.badges.size()
				],
				"东岩途→湖畔镇，北森林/洞窟，南海滩。",
				"按 N 打开世界地图，B 打开仓库。"
			])
			return
		await dlg.play_lines(["博士·青木：欢迎来到晨曦镇！", "选一只初始伙伴吧。"])
		var picker := get_tree().get_first_node_in_group("starter_picker")
		if picker and picker.has_method("open_picker"):
			picker.open_picker()
		return

	if is_trainer or is_gym_leader:
		if not GameState.get_flag("got_starter"):
			await dlg.play_lines(["先去找博士领取伙伴吧。"])
			return
		var flag := trainer_flag
		if flag == "" and is_gym_leader:
			flag = "beat_gym"
		if flag != "" and GameState.get_flag(flag):
			var after: Array = []
			for l in lines_after:
				after.append(l)
			if after.is_empty():
				after = ["再接再厉！"]
			await dlg.play_lines(after)
			return
		var before: Array = []
		for l in lines:
			before.append(l)
		if before.is_empty():
			before = ["战斗开始！"]
		await dlg.play_lines(before)
		GameState.return_position = get_tree().get_first_node_in_group("player").global_position
		var team: Array = []
		for p in trainer_party:
			if typeof(p) == TYPE_DICTIONARY:
				team.append({
					"species_id": str(p.get("species", p.get("species_id", "caterpie"))),
					"level": int(p.get("level", 5)),
				})
		var meta := {
			"flag": flag,
			"badge": trainer_badge,
			"money": trainer_money,
			"is_gym": is_gym_leader,
		}
		GameState.start_trainer_battle(npc_name, team, meta)
		return

	var arr: Array = []
	for l in lines:
		arr.append(l)
	await dlg.play_lines(arr)
