## 暂停/系统菜单：与右下角主角/背包/仓库/队伍分离，不堆叠信息
extends CanvasLayer

@onready var info: Label = $Panel/Margin/VBox/Info
@onready var party_label: Label = $Panel/Margin/VBox/Party
@onready var bag_label: Label = $Panel/Margin/VBox/Bag

func _ready() -> void:
	add_to_group("pause_menu")
	visible = false
	layer = 45
	$Panel/Margin/VBox/Buttons/Save.pressed.connect(_on_save)
	$Panel/Margin/VBox/Buttons/Heal.pressed.connect(_on_heal)
	$Panel/Margin/VBox/Buttons/Close.pressed.connect(close_menu)
	$Panel/Margin/VBox/Buttons/Title.pressed.connect(_on_title)
	if has_node("Panel/Margin/VBox/Extra/Box"):
		$Panel/Margin/VBox/Extra/Box.pressed.connect(func():
			_open_group("box_ui")
		)
		$Panel/Margin/VBox/Extra/Map.pressed.connect(func():
			_open_group("world_map_ui")
		)
	if has_node("Panel/Margin/VBox/Extra/Dex"):
		$Panel/Margin/VBox/Extra/Dex.pressed.connect(func():
			_open_group("dex_ui")
		)
	if has_node("Panel/Margin/VBox/Extra/Dist"):
		$Panel/Margin/VBox/Extra/Dist.pressed.connect(func():
			_open_group("distribution_ui")
		)
	if has_node("Panel/Margin/VBox/Extra/Evolve"):
		$Panel/Margin/VBox/Extra/Evolve.pressed.connect(func():
			_open_group("party_ui")
		)

func _close_others() -> void:
	for g in ["bag_ui", "box_ui", "party_ui", "hero_ui", "dex_ui", "world_map_ui", "distribution_ui"]:
		var n := get_tree().get_first_node_in_group(g)
		if n and n.visible:
			if n.has_method("close_ui"):
				n.close_ui()
			else:
				n.visible = false

func _open_group(gname: String) -> void:
	visible = false
	_close_others()
	var n := get_tree().get_first_node_in_group(gname)
	if n and n.has_method("open_ui"):
		n.open_ui()
	elif n and n.has_method("open_menu"):
		n.open_menu()

func open_menu() -> void:
	_close_others()
	visible = true
	_refresh()

func close_menu() -> void:
	visible = false

func close_ui() -> void:
	visible = false

func _refresh() -> void:
	var badge_s := "无"
	if GameState.badges.size() > 0:
		var parts: PackedStringArray = []
		for b in GameState.badges:
			parts.append(DataDB.badge_cn(str(b)))
		badge_s = "、".join(parts)
	info.text = "系统菜单\n%s  |  钱 %d  |  徽章 %s\n图鉴 见过 %d / 收服 %d\n地图 %s" % [
		GameState.player_name, GameState.money, badge_s,
		GameState.dex_seen_count(), GameState.dex_caught_count(),
		DataDB.map_cn(GameState.map_id)
	]
	party_label.text = "队伍 %d 只 · 仓库 %d 只\n（详细属性 / 进化：点右下「队伍」「仓库」）" % [
		GameState.party.size(), GameState.box.size()
	]
	var item_n := 0
	for k in GameState.bag.keys():
		item_n += int(GameState.bag[k])
	bag_label.text = "背包物品合计 %d\n（查看道具 / 对宠使用：点右下「背包」）\n快捷：P图鉴 B仓库 N地图 右下四圆钮" % item_n

func _on_save() -> void:
	var p := get_tree().get_first_node_in_group("player")
	if p:
		GameState.return_position = p.global_position
	GameState.save_game()
	info.text = "已存档 · 可继续冒险"

func _on_heal() -> void:
	if GameState.use_item("super_potion"):
		var mon := GameState.first_alive()
		if mon:
			mon.current_hp = mini(mon.max_hp, mon.current_hp + 50)
		GameState.toast("使用了好伤药")
		_refresh()
	elif GameState.use_item("potion"):
		var mon2 := GameState.first_alive()
		if mon2:
			mon2.current_hp = mini(mon2.max_hp, mon2.current_hp + 20)
		GameState.toast("使用了伤药")
		_refresh()
	else:
		info.text = "没有伤药了（可在背包使用）"

func _on_title() -> void:
	get_tree().change_scene_to_file("res://scenes/ui/title_screen.tscn")

func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventKey and event.pressed and event.physical_keycode == KEY_ESCAPE:
		close_menu()
		get_viewport().set_input_as_handled()