## 从 data/maps/*.json 搭建地图
class_name JsonMapBuilder
extends RefCounted

static func load_map_data(map_id: String) -> Dictionary:
	var path := "res://data/maps/%s.json" % map_id
	if not FileAccess.file_exists(path):
		push_error("地图不存在: " + path)
		return {}
	var f := FileAccess.open(path, FileAccess.READ)
	var data = JSON.parse_string(f.get_as_text())
	if typeof(data) != TYPE_DICTIONARY:
		return {}
	return data

static func build(parent: Node2D, map_id: String) -> Dictionary:
	## 返回 {start, name, bgm, tile, size}
	var data := load_map_data(map_id)
	if data.is_empty():
		return {"start": Vector2(64, 64), "name": map_id, "bgm": "overworld", "tile": 16.0, "size": Vector2(640, 360)}
	var T: float = float(data.get("tile_size", 16))
	var tiles: Array = data.get("tiles", [])
	var h := tiles.size()
	var w := 0
	if h > 0:
		w = str(tiles[0]).length()
	if w <= 0 or h <= 0:
		push_error("地图 tiles 为空: " + map_id)
		w = 40
		h = 28
	var map_size := Vector2(w * T, h * T)
	GameState.map_pixel_size = map_size

	# 地图外黑色遮罩（大一圈），避免透视到“虚空花纹”
	var void_pad := 2000.0
	MapCommon.add_rect(parent, Vector2(-void_pad, -void_pad), Vector2(map_size.x + void_pad * 2.0, map_size.y + void_pad * 2.0), Color(0.02, 0.02, 0.04, 1), -50)

	var floor_c := _col(data.get("floor", [0.3, 0.6, 0.35]))
	var path_c := _col(data.get("path", [0.75, 0.65, 0.45]))
	var water_c := _col(data.get("water", [0.25, 0.5, 0.85]))
	# floor
	MapCommon.add_rect(parent, Vector2.ZERO, map_size, floor_c, -20)
	parent.y_sort_enabled = true

	# per-tile
	for y in h:
		var row := str(tiles[y])
		for x in mini(w, row.length()):
			var ch := row.substr(x, 1)
			var pos := Vector2(x * T, y * T)
			match ch:
				"#":
					MapCommon.add_wall(parent, pos, Vector2(T, T), Color(0.12, 0.2, 0.12))
				"W":
					_make_water(parent, pos, T, water_c)
				"=":
					MapCommon.add_rect(parent, pos, Vector2(T, T), path_c, -15)
				"H":
					MapCommon.add_rect(parent, pos, Vector2(T, T), Color(0.9, 0.6, 0.75, 0.85), -14)
					_make_heal_tile(parent, pos + Vector2(T * 0.5, T * 0.5), T)
				"G":
					pass
				">":
					MapCommon.add_rect(parent, pos, Vector2(T, T), Color(0.95, 0.85, 0.2, 0.55), -12)
				_:
					pass

	# grass
	var enc: Dictionary = data.get("encounters", {})
	var rate := float(data.get("encounter_rate", 0.15))
	var g_entries: Array = enc.get("G", [])
	var g_table := _species_table(g_entries)
	var lv := _enc_levels(g_entries)
	var grass_tex := "res://assets/graphics/obj_grass.png"
	if str(data.get("grass_tex", "")) != "":
		grass_tex = "res://assets/graphics/%s" % str(data.get("grass_tex"))
	for y in h:
		var row2 := str(tiles[y])
		for x in mini(w, row2.length()):
			if row2.substr(x, 1) == "G":
				_make_one_grass(parent, Vector2(x * T + T * 0.5, y * T + T * 0.5), T, g_table, rate, lv.x, lv.y, grass_tex)

	# decors（缩小；同格同贴图只放一次，避免建筑重影）
	var placed_decors: Dictionary = {}
	for d in data.get("decors", []):
		if typeof(d) != TYPE_DICTIONARY:
			continue
		var tex: String = "res://assets/graphics/%s" % str(d.get("tex", ""))
		var dx := float(d.get("x", 0))
		var dy := float(d.get("y", 0))
		var sc := float(d.get("s", 0.28))
		sc = minf(sc, 0.32)
		var dkey := "%s@%.1f,%.1f" % [str(d.get("tex", "")), dx, dy]
		if placed_decors.has(dkey):
			continue
		placed_decors[dkey] = true
		var block := true
		if d.has("block"):
			block = bool(d.get("block"))
		MapCommon.add_sprite_obj(parent, tex, Vector2(dx * T, dy * T), sc, block)

	# warps（相邻同目标只显示一个标签，杜绝重影）
	var labeled_dests: Dictionary = {}
	for wp in data.get("warps", []):
		if typeof(wp) != TYPE_DICTIONARY:
			continue
		var wx := int(wp.get("x", 0))
		var wy := int(wp.get("y", 0))
		var to_id := str(wp.get("to", ""))
		var tx := int(wp.get("tx", 5))
		var ty := int(wp.get("ty", 5))
		var label := str(wp.get("label", "出口"))
		var show_label := true
		# 同一目的地 / 同一文案只留一个字
		# 同一目的地只显示一个标签（相邻格子共用）
		var key := to_id if to_id != "" else "%s_%d_%d" % [label, wx, wy]
		if labeled_dests.has(key):
			show_label = false
		else:
			labeled_dests[key] = true
		_make_map_warp(parent, Vector2(wx * T + T * 0.5, wy * T + T * 0.5), to_id, Vector2i(tx, ty), label, T, show_label)

	# npcs / trainers（同格只放一个，训练家优先；杜绝重叠人影）
	var placed_actors: Dictionary = {}
	for n in data.get("trainers", []):
		if typeof(n) != TYPE_DICTIONARY:
			continue
		var ax := int(round(float(n.get("x", 0))))
		var ay := int(round(float(n.get("y", 0))))
		var akey := "%d,%d" % [ax, ay]
		if placed_actors.has(akey):
			continue
		placed_actors[akey] = true
		_make_json_trainer(parent, n, T)
	for n in data.get("npcs", []):
		if typeof(n) != TYPE_DICTIONARY:
			continue
		var nx2 := int(round(float(n.get("x", 0))))
		var ny2 := int(round(float(n.get("y", 0))))
		var nkey := "%d,%d" % [nx2, ny2]
		if placed_actors.has(nkey):
			continue
		placed_actors[nkey] = true
		_make_json_npc(parent, n, T)
	# 交互点：钓鱼 / 道具 / 传说
	for sp in data.get("spots", []):
		if typeof(sp) == TYPE_DICTIONARY:
			_make_map_spot(parent, sp, T)

	# 地图名只显示在 HUD，避免与传送点标签重影

	var start: Array = data.get("player_start", [5, 5])
	var start_pos := Vector2(float(start[0]) * T + T * 0.5, float(start[1]) * T + T * 0.5)
	return {
		"start": start_pos,
		"name": str(data.get("name", map_id)),
		"bgm": str(data.get("bgm", "overworld")),
		"tile": T,
		"size": map_size,
		"cols": w,
		"rows": h,
	}

static func _col(arr) -> Color:
	if typeof(arr) == TYPE_ARRAY and arr.size() >= 3:
		return Color(float(arr[0]), float(arr[1]), float(arr[2]))
	return Color(0.3, 0.6, 0.35)

static func _species_table(entries: Array) -> PackedStringArray:
	var out: PackedStringArray = []
	for e in entries:
		if typeof(e) != TYPE_DICTIONARY:
			continue
		var sp := str(e.get("species", ""))
		var ww := int(e.get("weight", 10))
		for i in maxi(1, ww / 5):
			out.append(sp)
	if out.is_empty():
		out = PackedStringArray(["caterpie", "oddish"])
	return out

static func _enc_levels(entries: Array) -> Vector2i:
	var mn := 99
	var mx := 1
	var any := false
	for e in entries:
		if typeof(e) != TYPE_DICTIONARY:
			continue
		any = true
		mn = mini(mn, int(e.get("min_lv", 3)))
		mx = maxi(mx, int(e.get("max_lv", 8)))
	if not any:
		return Vector2i(3, 8)
	return Vector2i(maxi(1, mn), maxi(mn, mx))

static func _make_water(parent: Node2D, pos: Vector2, T: float, water_c: Color) -> void:
	## 水域碰撞放 layer2：不会冲浪时玩家 mask 含 2 则挡路；可冲浪时去掉 2 即可过水
	var body := StaticBody2D.new()
	body.position = pos + Vector2(T * 0.5, T * 0.5)
	body.collision_layer = 2
	body.collision_mask = 0
	body.add_to_group("water_tile")
	var cs := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(T, T)
	cs.shape = shape
	body.add_child(cs)
	if ResourceLoader.exists("res://assets/graphics/water_0.png"):
		var spr := Sprite2D.new()
		spr.texture = load("res://assets/graphics/water_0.png")
		spr.centered = true
		var tw := float(spr.texture.get_width())
		var th := float(spr.texture.get_height())
		spr.scale = Vector2(T / maxf(1.0, tw), T / maxf(1.0, th))
		body.add_child(spr)
	else:
		var vis := ColorRect.new()
		vis.size = Vector2(T, T)
		vis.position = -Vector2(T, T) * 0.5
		vis.color = water_c
		body.add_child(vis)
	parent.add_child(body)

static func _make_one_grass(parent: Node2D, center: Vector2, T: float, table: PackedStringArray, rate: float, min_lv: int = 3, max_lv: int = 12, grass_tex: String = "res://assets/graphics/obj_grass.png") -> void:
	var a := Area2D.new()
	a.set_script(load("res://scripts/world/tall_grass.gd"))
	a.position = center
	a.collision_layer = 1
	a.collision_mask = 1
	a.set("encounter_rate", rate)
	a.set("species_table", table)
	a.set("min_level", min_lv)
	a.set("max_level", max_lv)
	var cs := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(T * 0.9, T * 0.9)
	cs.shape = rect
	a.add_child(cs)
	if ResourceLoader.exists(grass_tex):
		var g := Sprite2D.new()
		g.texture = load(grass_tex)
		g.centered = true
		g.scale = Vector2(0.28, 0.28)
		a.add_child(g)
	else:
		var spr := ColorRect.new()
		spr.size = Vector2(T, T)
		spr.position = Vector2(-T * 0.5, -T * 0.5)
		spr.color = Color(0.12, 0.42, 0.14, 0.9)
		a.add_child(spr)
	parent.add_child(a)

static func _make_heal_tile(parent: Node2D, center: Vector2, T: float) -> void:
	var a := Area2D.new()
	a.set_script(load("res://scripts/world/heal_tile.gd"))
	a.position = center
	a.collision_layer = 1
	a.collision_mask = 1
	var cs := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(T, T)
	cs.shape = rect
	a.add_child(cs)
	parent.add_child(a)

static func _make_map_warp(parent: Node2D, center: Vector2, to_id: String, cell: Vector2i, label: String, T: float, show_label: bool = true) -> void:
	var a := Area2D.new()
	a.set_script(load("res://scripts/world/map_warp.gd"))
	a.position = center
	a.collision_layer = 1
	a.collision_mask = 1
	a.monitoring = true
	a.set("target_map_id", to_id)
	a.set("target_cell", cell)
	a.set("prompt", label)
	var cs := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	# 略小于一格，避免边缘误触/卡墙
	rect.size = Vector2(T * 0.85, T * 0.85)
	cs.shape = rect
	a.add_child(cs)
	var vis := ColorRect.new()
	vis.size = Vector2(T * 0.7, T * 0.7)
	vis.position = -vis.size * 0.5
	vis.color = Color(0.95, 0.85, 0.2, 0.7)
	a.add_child(vis)
	# 不在世界里画文字标签（避免与 HUD/指引重影）；只保留色块出口
	# prompt 仍写入 map_warp，靠近时由 HUD 提示
	parent.add_child(a)

static func _make_json_npc(parent: Node2D, conf: Dictionary, T: float) -> void:
	var spr_name := str(conf.get("sprite", "npc.png"))
	var path := "res://assets/graphics/%s" % spr_name
	if not ResourceLoader.exists(path):
		path = "res://assets/graphics/npc.png"
	var kind := str(conf.get("kind", "talk"))
	var c := {
		"npc_name": str(conf.get("name", "NPC")),
		"lines": PackedStringArray(conf.get("lines", [])),
	}
	match kind:
		"starter_prof":
			c["is_starter_prof"] = true
		"healer":
			c["is_healer"] = true
		"seller":
			c["is_seller"] = true
		"pc":
			c["is_pc"] = true
	MapCommon.make_npc(parent, path, Vector2(float(conf.get("x", 0)), float(conf.get("y", 0))), c, 0.22)

static func _make_json_trainer(parent: Node2D, conf: Dictionary, T: float) -> void:
	var spr_name := str(conf.get("sprite", "npc.png"))
	var path := "res://assets/graphics/%s" % spr_name
	if not ResourceLoader.exists(path):
		path = "res://assets/graphics/npc.png"
	var c := {
		"npc_name": str(conf.get("name", "训练家")),
		"lines": PackedStringArray(conf.get("lines_before", [])),
		"is_trainer": true,
		"trainer_party": conf.get("party", []),
		"lines_after": PackedStringArray(conf.get("lines_after", [])),
		"trainer_flag": str(conf.get("flag", "")),
		"trainer_badge": str(conf.get("badge", "")),
		"trainer_money": int(conf.get("money", 200)),
		"is_gym_leader": str(conf.get("kind", "")) == "gym",
	}
	MapCommon.make_npc(parent, path, Vector2(float(conf.get("x", 0)), float(conf.get("y", 0))), c, 0.22)

static func _make_map_spot(parent: Node2D, conf: Dictionary, T: float) -> void:
	var a := Area2D.new()
	a.set_script(load("res://scripts/world/map_spot.gd"))
	var x := float(conf.get("x", 0))
	var y := float(conf.get("y", 0))
	a.position = Vector2(x * T + T * 0.5, y * T + T * 0.5)
	a.collision_layer = 1
	a.collision_mask = 1
	a.set("spot_kind", str(conf.get("kind", "fish")))
	a.set("spot_id", str(conf.get("id", "")))
	a.set("label_text", str(conf.get("label", "")))
	a.set("lines", PackedStringArray(conf.get("lines", [])))
	a.set("min_level", int(conf.get("min_lv", conf.get("min_level", 5))))
	a.set("max_level", int(conf.get("max_lv", conf.get("max_level", 15))))
	a.set("item_id", str(conf.get("item", conf.get("item_id", ""))))
	a.set("item_count", int(conf.get("count", conf.get("item_count", 1))))
	a.set("once_flag", str(conf.get("flag", conf.get("once_flag", ""))))
	a.set("money_reward", int(conf.get("money", 0)))
	var table: PackedStringArray = []
	for e in conf.get("species", conf.get("encounters", [])):
		if typeof(e) == TYPE_STRING:
			table.append(str(e))
		elif typeof(e) == TYPE_DICTIONARY:
			var spn := str(e.get("species", ""))
			var w := int(e.get("weight", 10))
			for _i in maxi(1, w / 5):
				if spn != "":
					table.append(spn)
	a.set("species_table", table)
	var cs := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(T * 0.95, T * 0.95)
	cs.shape = rect
	a.add_child(cs)
	var kind := str(conf.get("kind", "fish"))
	var col := Color(0.3, 0.7, 1.0, 0.55)
	if kind == "item":
		col = Color(1.0, 0.85, 0.2, 0.65)
	elif kind == "legend":
		col = Color(0.95, 0.4, 0.95, 0.55)
	var vis := ColorRect.new()
	vis.size = Vector2(T * 0.7, T * 0.7)
	vis.position = -vis.size * 0.5
	vis.color = col
	a.add_child(vis)
	# 交互点只用色块区分，不挂文字（避免重影）
	# fish=蓝 item=黄 legend=紫
	parent.add_child(a)

