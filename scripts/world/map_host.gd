## 通用地图宿主：按 GameState.map_id 加载 JSON
extends Node2D

@onready var world: Node2D = $World

func _ready() -> void:
	# 战斗原位返回：在建图前就切回进战地图，避免仍按错误 map 生成
	if str(GameState.battle_exit_mode) != "whiteout" and GameState.battle_return_active:
		if GameState.battle_return_map != "":
			GameState.map_id = GameState.battle_return_map
		if GameState.battle_return_pos != Vector2.ZERO:
			GameState.return_position = GameState.battle_return_pos
			GameState.spawn_cell = Vector2i(-1, -1)
	elif str(GameState.battle_exit_mode) == "whiteout":
		GameState.map_id = "dawn_town"
		if GameState.spawn_cell.x < 0:
			GameState.spawn_cell = Vector2i(10, 12)
	var map_id := GameState.map_id
	if map_id == "":
		map_id = "dawn_town"
		GameState.map_id = map_id
	GameState.visit_map(map_id)
	for c in world.get_children():
		c.queue_free()
	await get_tree().process_frame
	var info: Dictionary = JsonMapBuilder.build(world, map_id)
	var Tinfo := float(info.get("tile", 16))
	GameState.nav_tile_size = Tinfo
	GameState.map_pixel_size = info.get("size", Vector2(640, 360))
	if GameState.nav_active:
		GameState.refresh_navigation_target()
	AudioBus.play_bgm(str(info.get("bgm", "overworld")))
	var player := $Player
	var T := float(info.get("tile", 16))
	var map_size: Vector2 = info.get("size", Vector2(640, 360))
	# 战斗归还：优先进战坐标；仅 whiteout 才用 spawn_cell（疗愈所）
	var used_battle_return := false
	if str(GameState.battle_exit_mode) != "whiteout" and GameState.battle_return_active and GameState.battle_return_pos != Vector2.ZERO:
		if GameState.battle_return_map != "":
			map_id = GameState.battle_return_map
			GameState.map_id = map_id
		player.global_position = GameState.battle_return_pos
		GameState.return_position = GameState.battle_return_pos
		GameState.spawn_cell = Vector2i(-1, -1)
		used_battle_return = true
	elif str(GameState.battle_exit_mode) == "whiteout" and GameState.spawn_cell.x >= 0:
		player.global_position = Vector2(GameState.spawn_cell.x * T + T * 0.5, GameState.spawn_cell.y * T + T * 0.5)
		GameState.spawn_cell = Vector2i(-1, -1)
	elif GameState.spawn_cell.x >= 0 and not GameState.battle_return_active:
		player.global_position = Vector2(GameState.spawn_cell.x * T + T * 0.5, GameState.spawn_cell.y * T + T * 0.5)
		GameState.spawn_cell = Vector2i(-1, -1)
	elif GameState.return_position != Vector2.ZERO and GameState.map_id == map_id:
		player.global_position = GameState.return_position
	else:
		player.global_position = info.get("start", Vector2(64, 64))
	# 夹紧到地图内，防止出生在墙外
	player.global_position.x = clampf(player.global_position.x, T + 4.0, map_size.x - T - 4.0)
	player.global_position.y = clampf(player.global_position.y, T + 4.0, map_size.y - T - 4.0)
	GameState.return_position = player.global_position
	if used_battle_return or str(GameState.battle_exit_mode) == "field":
		GameState.clear_battle_return()
		GameState.clear_pre_battle_stand()
		GameState.battle_exit_mode = "field"
	elif str(GameState.battle_exit_mode) == "whiteout":
		GameState.battle_exit_mode = "field"
		GameState.clear_battle_return()
	player.set("frozen", false)
	_setup_camera(player, map_size)
	var map_title := str(info.get("name", "")).strip_edges()
	if map_title == "" or map_title == map_id:
		map_title = DataDB.map_cn(map_id)
	$HUD/MapName.text = map_title
	var mini := get_node_or_null("MiniMap")
	if mini and mini.has_method("setup_for_map"):
		mini.setup_for_map(map_id, player, T)
	_refresh_party_strip()
	if not GameState.toast_requested.is_connected(_on_toast):
		GameState.toast_requested.connect(_on_toast)
	if not GameState.party_changed.is_connected(_refresh_party_strip):
		GameState.party_changed.connect(_refresh_party_strip)
	# 虚线寻路指引
	if get_node_or_null("PathGuide") == null:
		var pg := Node2D.new()
		pg.name = "PathGuide"
		pg.set_script(load("res://scripts/world/path_guide.gd"))
		add_child(pg)
	GameState.refresh_navigation_target()
	set_process(true)
	# 若升级后有待学技能，弹窗
	if GameState.has_meta("pending_move_learn"):
		GameState.remove_meta("pending_move_learn")
	GameState.request_move_learn_ui()


func _setup_camera(player: Node, map_size: Vector2) -> void:
	var cam: Camera2D = player.get_node_or_null("Camera2D")
	if cam == null:
		return
	cam.enabled = true
	cam.make_current()
	# 限制在地图像素范围内，看不到地图外
	cam.limit_left = 0
	cam.limit_top = 0
	cam.limit_right = int(map_size.x)
	cam.limit_bottom = int(map_size.y)
	cam.limit_smoothed = true
	# 小地图时避免露边：若地图比视口小，居中限制
	var vp := get_viewport().get_visible_rect().size
	if map_size.x < vp.x:
		var pad_x := int((vp.x - map_size.x) * 0.5)
		cam.limit_left = -pad_x
		cam.limit_right = int(map_size.x) + pad_x
	if map_size.y < vp.y:
		var pad_y := int((vp.y - map_size.y) * 0.5)
		cam.limit_top = -pad_y
		cam.limit_bottom = int(map_size.y) + pad_y
	# 强制刷新一次
	cam.reset_smoothing()
	cam.force_update_scroll()

func _on_toast(t: String) -> void:
	$HUD/Toast.text = t
	$HUD/Toast.visible = true
	await get_tree().create_timer(1.6).timeout
	$HUD/Toast.visible = false

func _refresh_party_strip() -> void:
	var s := "队伍 "
	if GameState.party.is_empty():
		s += "（空）"
	else:
		for m in GameState.party:
			var mon: MonsterInstance = m
			s += " [%s 等级%d %d/%d]" % [mon.nickname, mon.level, mon.current_hp, mon.max_hp]
	$HUD/PartyStrip.text = s

func _ui_busy() -> bool:
	for g in ["dex_ui", "pause_menu", "box_ui", "world_map_ui", "starter_picker", "dialogue_box", "distribution_ui", "bag_ui", "party_ui", "hero_ui"]:
		var n := get_tree().get_first_node_in_group(g)
		if n and n.visible:
			return true
	var act := get_tree().get_first_node_in_group("activity_ui")
	if act and act.has_node("GiftModal") and act.get_node("GiftModal").visible:
		return true
	return false

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("menu"):
		pass
	if _ui_busy():
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var k := event as InputEventKey
		if k.physical_keycode == KEY_N:
			var wm := get_tree().get_first_node_in_group("world_map_ui")
			if wm and wm.has_method("open_ui"):
				wm.open_ui()
		if k.physical_keycode == KEY_M:
			var mm := get_tree().get_first_node_in_group("mini_map")
			if mm and mm.has_method("toggle"):
				mm.toggle()
		if k.physical_keycode == KEY_V:
			var du := get_tree().get_first_node_in_group("distribution_ui")
			if du and du.has_method("open_ui"):
				du.open_ui()
		if k.physical_keycode == KEY_B:
			var boxui := get_tree().get_first_node_in_group("box_ui")
			if boxui and boxui.has_method("open_ui"):
				boxui.open_ui()
		if k.physical_keycode == KEY_P:
			var dexui := get_tree().get_first_node_in_group("dex_ui")
			if dexui and dexui.has_method("open_ui"):
				dexui.open_ui()

func _process(_dt: float) -> void:
	_update_warp_hint()

func _update_warp_hint() -> void:
	var hint := get_node_or_null("HUD/Hint")
	if hint == null:
		return
	var base := "Z对话 C菜单 P图鉴 B仓库 N世界地图 M小地图 V分布"
	var player := get_node_or_null("Player")
	if player == null:
		hint.text = base
		return
	var best := ""
	var best_d := 28.0
	for n in get_tree().get_nodes_in_group("interactable"):
		pass
	# map warps are not interactable group; scan Area2D under World
	var world := get_node_or_null("World")
	if world:
		var stack: Array = world.get_children()
		while stack.size() > 0:
			var a = stack.pop_back()
			for ch in a.get_children():
				stack.append(ch)
			if a is Area2D and a.get("target_map_id") != null:
				var tid := str(a.get("target_map_id"))
				if tid == "":
					continue
				var d: float = player.global_position.distance_to((a as Node2D).global_position)
				if d < best_d:
					best_d = d
					var prompt := str(a.get("prompt"))
					if prompt == "":
						prompt = "出口"
					best = prompt
	var nav := ""
	if GameState.nav_active:
		var dn := GameState.nav_dest_name if GameState.nav_dest_name != "" else GameState.nav_dest_map
		if GameState.map_id == GameState.nav_dest_map:
			nav = "指引：已到达 %s  |  " % dn
		else:
			nav = "指引：→ %s（下一站 %s）  |  " % [dn, GameState.nav_next_hint]
	if best != "":
		hint.text = "%s出口：%s（走进黄色格子传送）  |  %s" % [nav, best, base]
	else:
		hint.text = "%s%s" % [nav, base]

