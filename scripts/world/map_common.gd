## 地图搭建共用工具（静态函数）
class_name MapCommon
extends RefCounted

const T := 16.0

static func cell(x: float, y: float) -> Vector2:
	return Vector2(x * T, y * T)

static func add_rect(parent: Node2D, pos: Vector2, size: Vector2, color: Color, z: int = 0) -> ColorRect:
	var r := ColorRect.new()
	r.position = pos
	r.size = size
	r.color = color
	r.z_index = z
	parent.add_child(r)
	return r

static func add_wall(parent: Node2D, pos: Vector2, size: Vector2, color: Color = Color(0.12, 0.28, 0.12)) -> void:
	var body := StaticBody2D.new()
	body.position = pos + size * 0.5
	body.collision_layer = 1
	body.collision_mask = 1
	var cs := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = size
	cs.shape = shape
	body.add_child(cs)
	var vis := ColorRect.new()
	vis.size = size
	vis.position = -size * 0.5
	vis.color = color
	body.add_child(vis)
	parent.add_child(body)

static func _fit_scale(tex: Texture2D, target_h_px: float, max_s: float = 0.45) -> float:
	if tex == null:
		return 0.25
	var th := float(tex.get_height())
	if th <= 1.0:
		return 0.25
	return minf(max_s, target_h_px / th)

static func add_sprite_obj(parent: Node2D, tex_path: String, pos: Vector2, scl: float = 0.28, block: bool = true) -> Sprite2D:
	var spr := Sprite2D.new()
	if ResourceLoader.exists(tex_path):
		spr.texture = load(tex_path)
	elif FileAccess.file_exists(ProjectSettings.globalize_path(tex_path)):
		var img := Image.load_from_file(ProjectSettings.globalize_path(tex_path))
		if img:
			spr.texture = ImageTexture.create_from_image(img)
	spr.centered = true
	# 脚底对齐格子中心偏下，减少“浮空/互叠”
	var foot := Vector2(pos.x + T * 0.5, pos.y + T * 0.85)
	spr.position = foot
	if spr.texture:
		# 以 tile 高度约束缩放，避免建筑/树巨型重叠
		var auto_s := _fit_scale(spr.texture, T * 2.2, 0.34)
		scl = minf(scl, auto_s)
	spr.scale = Vector2(scl, scl)
	spr.z_index = int(clamp(foot.y / 4.0, 1.0, 200.0))
	spr.y_sort_enabled = false
	parent.add_child(spr)
	if block and spr.texture:
		var body := StaticBody2D.new()
		body.position = foot + Vector2(0, 2)
		body.collision_layer = 1
		body.collision_mask = 1
		var cs := CollisionShape2D.new()
		var shape := RectangleShape2D.new()
		# 碰撞只占底部一小块，避免大体积堵住整条路
		var tw := minf(T * 0.9, spr.texture.get_width() * scl * 0.45)
		var th := minf(T * 0.55, spr.texture.get_height() * scl * 0.2)
		shape.size = Vector2(maxi(8, tw), maxi(6, th))
		cs.shape = shape
		body.add_child(cs)
		parent.add_child(body)
	return spr

static func add_border(parent: Node2D, cols: float, rows: float, color: Color = Color(0.1, 0.25, 0.1)) -> void:
	var w := cols * T
	var h := rows * T
	add_wall(parent, Vector2(0, 0), Vector2(w, T), color)
	add_wall(parent, Vector2(0, h - T), Vector2(w, T), color)
	add_wall(parent, Vector2(0, 0), Vector2(T, h), color)
	add_wall(parent, Vector2(w - T, 0), Vector2(T, h), color)

static func make_grass_patch(parent: Node2D, x0: int, y0: int, x1: int, y1: int, table: PackedStringArray, min_lv: int, max_lv: int, rate: float = 0.14, color: Color = Color(0.12, 0.42, 0.14, 0.9)) -> void:
	for y in range(y0, y1 + 1):
		for x in range(x0, x1 + 1):
			var a := Area2D.new()
			a.set_script(load("res://scripts/world/tall_grass.gd"))
			a.position = cell(x, y) + Vector2(T * 0.5, T * 0.5)
			a.collision_layer = 1
			a.collision_mask = 1
			a.set("encounter_rate", rate)
			a.set("species_table", table)
			a.set("min_level", min_lv)
			a.set("max_level", max_lv)
			var cs := CollisionShape2D.new()
			var rect := RectangleShape2D.new()
			rect.size = Vector2(T, T)
			cs.shape = rect
			a.add_child(cs)
			if ResourceLoader.exists("res://assets/graphics/obj_grass.png"):
				var g := Sprite2D.new()
				g.texture = load("res://assets/graphics/obj_grass.png")
				g.centered = true
				g.scale = Vector2(0.28, 0.28)
				a.add_child(g)
			else:
				var spr := ColorRect.new()
				spr.size = Vector2(T, T)
				spr.position = Vector2(-T * 0.5, -T * 0.5)
				spr.color = color
				a.add_child(spr)
			parent.add_child(a)

static func resolve_char_texture_path(tex_path: String) -> String:
	## sheet 优先降级为单帧立绘，避免 4x4 整图当一个角色显示成「多人重叠」
	var p := tex_path
	if p.ends_with("_sheet.png"):
		var single := p.replace("_sheet.png", ".png")
		if ResourceLoader.exists(single):
			return single
	if not ResourceLoader.exists(p):
		if ResourceLoader.exists("res://assets/graphics/npc.png"):
			return "res://assets/graphics/npc.png"
		if ResourceLoader.exists("res://assets/graphics/char_npc_sheet.png"):
			return "res://assets/graphics/char_npc_sheet.png"
	return p


static func apply_char_sprite(spr: Sprite2D, tex_path: String, target_h_px: float = T * 1.55, max_s: float = 0.22) -> float:
	## 配置角色精灵：自动识别 4x4 行走图，只显示朝下待机帧
	var path := resolve_char_texture_path(tex_path)
	spr.texture = null
	if ResourceLoader.exists(path):
		spr.texture = load(path)
	elif FileAccess.file_exists(ProjectSettings.globalize_path(path)):
		var img := Image.load_from_file(ProjectSettings.globalize_path(path))
		if img and not img.is_empty():
			spr.texture = ImageTexture.create_from_image(img)
	if spr.texture == null:
		spr.hframes = 1
		spr.vframes = 1
		spr.frame = 0
		return 0.18
	var tw := float(spr.texture.get_width())
	var th := float(spr.texture.get_height())
	var looks_sheet := path.ends_with("_sheet.png")
	# 方图且可被 4 整除、边长够大 → 行走图
	if (not looks_sheet) and tw >= 256.0 and th >= 256.0 and absf(tw - th) < 1.0:
		if int(tw) % 4 == 0 and int(th) % 4 == 0:
			looks_sheet = true
	var scl := 0.18
	if looks_sheet:
		spr.hframes = 4
		spr.vframes = 4
		# 行0=下，列0=站立
		spr.frame = 0
		var frame_h := th / 4.0
		scl = minf(max_s, target_h_px / maxf(1.0, frame_h))
	else:
		spr.hframes = 1
		spr.vframes = 1
		spr.frame = 0
		scl = minf(max_s, target_h_px / maxf(1.0, th))
	spr.centered = true
	spr.flip_h = false
	return clampf(scl, 0.10, max_s)


static func make_npc(parent: Node2D, tex_path: String, c: Vector2, conf: Dictionary, scale: float = 0.18) -> void:
	var npc := Area2D.new()
	npc.set_script(load("res://scripts/world/npc.gd"))
	npc.position = cell(c.x, c.y) + Vector2(T * 0.5, T * 0.5)
	npc.collision_layer = 1
	npc.collision_mask = 1
	npc.monitoring = true
	for k in conf.keys():
		npc.set(k, conf[k])
	var cs := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 10
	cs.shape = circle
	npc.add_child(cs)
	# 阻挡体积更小，避免人物互相卡死
	var block := StaticBody2D.new()
	block.collision_layer = 1
	block.collision_mask = 1
	var bcs := CollisionShape2D.new()
	var bshape := RectangleShape2D.new()
	bshape.size = Vector2(10, 10)
	bcs.shape = bshape
	block.add_child(bcs)
	npc.add_child(block)
	var spr := Sprite2D.new()
	var final_s := apply_char_sprite(spr, tex_path, T * 1.55, minf(0.22, maxf(0.14, scale)))
	spr.scale = Vector2(final_s, final_s)
	spr.position = Vector2(0, -2)
	npc.z_index = int(clamp(npc.position.y / 4.0, 2.0, 200.0))
	npc.add_child(spr)
	# 不在地图上挂名字 Label（避免与 HUD/指引重影）；名字只在对话时出现
	parent.add_child(npc)

static func make_warp(parent: Node2D, c: Vector2, target_scene: String, spawn: Vector2, label: String, color: Color = Color(0.9, 0.85, 0.2, 0.85)) -> void:
	var a := Area2D.new()
	a.set_script(load("res://scripts/world/warp_zone.gd"))
	a.position = cell(c.x, c.y) + Vector2(T * 0.5, T * 0.5)
	a.collision_layer = 1
	a.collision_mask = 1
	a.set("target_scene", target_scene)
	a.set("spawn_position", spawn)
	a.set("prompt", label)
	var cs := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(T * 1.2, T * 1.2)
	cs.shape = rect
	a.add_child(cs)
	var vis := ColorRect.new()
	vis.size = Vector2(T * 1.2, T * 1.2)
	vis.position = -vis.size * 0.5
	vis.color = color
	a.add_child(vis)
	# 不画世界文字，避免重影
	parent.add_child(a)
