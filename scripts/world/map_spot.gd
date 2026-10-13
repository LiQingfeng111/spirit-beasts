## 地图交互点：钓鱼 / 捡道具 / 定点传说战
extends Area2D

@export var spot_kind: String = "fish"
@export var spot_id: String = ""
@export var label_text: String = ""
@export var lines: PackedStringArray = []
@export var species_table: PackedStringArray = []
@export var min_level: int = 5
@export var max_level: int = 15
@export var item_id: String = ""
@export var item_count: int = 1
@export var once_flag: String = ""
@export var money_reward: int = 0

func _ready() -> void:
	add_to_group("interactable")

func on_interact(_player: Node) -> void:
	var dlg := get_tree().get_first_node_in_group("dialogue_box")
	if dlg == null:
		return
	AudioBus.play_sfx("notice")
	if once_flag != "" and GameState.get_flag(once_flag):
		await dlg.play_lines(["（已经互动过了）"])
		return
	match spot_kind:
		"fish":
			await _do_fish(dlg)
		"item":
			await _do_item(dlg)
		"legend":
			await _do_legend(dlg)
		_:
			var arr: Array = []
			for l in lines:
				arr.append(l)
			if arr.is_empty():
				arr = ["没什么特别的。"]
			await dlg.play_lines(arr)

func _do_fish(dlg: Node) -> void:
	if not GameState.get_flag("got_starter"):
		await dlg.play_lines(["还没有伙伴，不适合钓鱼。"])
		return
	if not GameState.has_usable_mon():
		await dlg.play_lines(["队伍里没有能战斗的宝可梦。"])
		return
	var intro: Array = []
	for l in lines:
		intro.append(l)
	if intro.is_empty():
		intro = ["甩出鱼线……", "有反应！"]
	else:
		intro.append("……鱼漂动了！")
	await dlg.play_lines(intro)
	if species_table.is_empty():
		species_table = PackedStringArray(["magikarp", "goldeen", "tentacool"])
	if randf() < 0.12:
		await dlg.play_lines(["……什么都没钓到。再试一次吧。"])
		return
	var sid: String = species_table[randi_range(0, species_table.size() - 1)]
	var lv := randi_range(mini(min_level, max_level), maxi(min_level, max_level))
	var pl := get_tree().get_first_node_in_group("player")
	if pl:
		GameState.return_position = pl.global_position
	GameState.start_wild_battle(sid, lv)

func _do_item(dlg: Node) -> void:
	var intro: Array = []
	for l in lines:
		intro.append(l)
	if intro.is_empty():
		intro = ["发现了闪光的东西！"]
	await dlg.play_lines(intro)
	if item_id != "":
		GameState.add_item(item_id, maxi(1, item_count))
		var nm := item_id
		if DataDB.has_method("item_cn"):
			nm = str(DataDB.item_cn(item_id))
		GameState.toast("获得 %s x%d" % [nm, maxi(1, item_count)])
		GameState.request_autosave("spot")
	if money_reward > 0:
		GameState.add_money(money_reward)
		GameState.toast("获得 %d 文" % money_reward)
		GameState.request_autosave("spot")
	if once_flag != "":
		GameState.set_flag(once_flag, true)

func _do_legend(dlg: Node) -> void:
	if not GameState.get_flag("got_starter"):
		await dlg.play_lines(["一股强大的气息……还是先去找博士吧。"])
		return
	if not GameState.has_usable_mon():
		await dlg.play_lines(["队伍状态不佳，不适合挑战。"])
		return
	var intro: Array = []
	for l in lines:
		intro.append(l)
	if intro.is_empty():
		intro = ["传说中的存在现身了！"]
	await dlg.play_lines(intro)
	if species_table.is_empty():
		return
	var sid: String = species_table[0]
	var lv := randi_range(maxi(40, min_level), maxi(min_level, max_level))
	if once_flag != "":
		GameState.set_flag(once_flag + "_seen", true)
	var pl := get_tree().get_first_node_in_group("player")
	if pl:
		GameState.return_position = pl.global_position
	GameState.start_wild_battle(sid, lv)
