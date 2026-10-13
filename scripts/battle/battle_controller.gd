## 战斗主控制器
## 流程：选指令 → 结算双方行动 → 检查胜负 → 再选指令
## 状态用字符串简单状态机，入门最清晰
extends Node2D

enum Phase { INTRO, COMMAND, MOVE_SELECT, ITEM_SELECT, PARTY_SELECT, ANIM, WIN, LOSE }

var phase: int = Phase.INTRO
var player_mon: MonsterInstance
var enemy_mon: MonsterInstance
var enemy_team: Array = []
var enemy_index: int = 0
var is_trainer: bool = false
var trainer_name: String = ""
var can_catch: bool = true
var action_queue: Array = []
var busy: bool = false

@onready var bg: TextureRect = $BG
@onready var enemy_sprite: TextureRect = $EnemySprite
@onready var player_sprite: TextureRect = $PlayerSprite
@onready var enemy_info: Label = %EnemyInfo
@onready var player_info: Label = %PlayerInfo
@onready var enemy_hp: ProgressBar = %EnemyHP
@onready var player_hp: ProgressBar = %PlayerHP
@onready var log_label: Label = %Log
@onready var cmd_box: Control = %CommandBox
@onready var move_box: VBoxContainer = %MoveBox
@onready var item_box: VBoxContainer = %ItemBox
var _dyn_item_btns: Array = []
var player_aura: TextureRect
var player_ring: TextureRect
var _aura_pulse: float = 0.0
var party_layer: CanvasLayer = null
var party_panel: PanelContainer = null
var party_list: VBoxContainer = null
var party_title: Label = null
var party_cancel_btn: Button = null
var party_compulsory: bool = false
var party_switch_busy: bool = false

func _ready() -> void:
	_ensure_player_aura()
	_style_battle_panels()
	_setup_from_state()
	if not is_inside_tree():
		return
	# setup 可能因无可用精灵而切走场景；此时不要继续初始化
	var tree := get_tree()
	if tree == null:
		return
	var cur = tree.current_scene
	if cur != null:
		var spath := str(cur.scene_file_path)
		if spath != "" and spath.find("battle") < 0:
			return
	_wire_buttons()
	_ensure_party_ui()
	_show_commands(false)
	_show_moves(false)
	_show_items(false)
	_show_party(false)
	await _run_intro()


func _ensure_player_aura() -> void:
	if player_aura != null and is_instance_valid(player_aura):
		return
	# 柔光底 + 外圈，突出“我方”并减轻沙地/亮色背景上的色差不明显
	player_aura = TextureRect.new()
	player_aura.name = "PlayerAura"
	player_aura.mouse_filter = Control.MOUSE_FILTER_IGNORE
	player_aura.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	player_aura.stretch_mode = TextureRect.STRETCH_SCALE
	player_aura.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	player_aura.texture = _make_radial_glow(Color(0.35, 0.85, 1.0, 0.55), Color(0.2, 0.55, 1.0, 0.0), 160)
	add_child(player_aura)

	player_ring = TextureRect.new()
	player_ring.name = "PlayerRing"
	player_ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	player_ring.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	player_ring.stretch_mode = TextureRect.STRETCH_SCALE
	player_ring.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	player_ring.texture = _make_ring_tex(Color(1.0, 0.95, 0.55, 0.95), Color(0.4, 0.9, 1.0, 0.35), 160, 0.72, 0.9)
	add_child(player_ring)

	# 保证在精灵下方
	if player_sprite:
		var idx := player_sprite.get_index()
		move_child(player_aura, max(0, idx))
		move_child(player_ring, max(0, idx + 1))
		move_child(player_sprite, max(0, idx + 2))


func _make_radial_glow(inner: Color, outer: Color, tex_size: int) -> Texture2D:
	var img: Image = Image.create(tex_size, tex_size, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var cx: float = (tex_size - 1) * 0.5
	var cy: float = (tex_size - 1) * 0.55
	var rx: float = float(tex_size) * 0.48
	var ry: float = float(tex_size) * 0.36
	for y in range(tex_size):
		for x in range(tex_size):
			var dx: float = (float(x) - cx) / rx
			var dy: float = (float(y) - cy) / ry
			var d: float = sqrt(dx * dx + dy * dy)
			if d > 1.0:
				continue
			var falloff: float = clampf(1.0 - d, 0.0, 1.0)
			falloff *= falloff
			img.set_pixel(x, y, inner.lerp(outer, 1.0 - falloff))
	return ImageTexture.create_from_image(img)


func _make_ring_tex(edge: Color, soft: Color, tex_size: int, inner_r: float, outer_r: float) -> Texture2D:
	var img: Image = Image.create(tex_size, tex_size, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var cx: float = (tex_size - 1) * 0.5
	var cy: float = (tex_size - 1) * 0.58
	var rx: float = float(tex_size) * 0.46
	var ry: float = float(tex_size) * 0.30
	for y in range(tex_size):
		for x in range(tex_size):
			var dx: float = (float(x) - cx) / rx
			var dy: float = (float(y) - cy) / ry
			var d: float = sqrt(dx * dx + dy * dy)
			if d < inner_r or d > outer_r:
				continue
			var mid: float = (inner_r + outer_r) * 0.5
			var band: float = maxf(0.001, (outer_r - inner_r) * 0.5)
			var alpha: float = 1.0 - absf(d - mid) / band
			alpha = clampf(alpha, 0.0, 1.0)
			alpha *= alpha
			var col: Color = edge.lerp(soft, 1.0 - alpha)
			col.a *= alpha
			img.set_pixel(x, y, col)
	return ImageTexture.create_from_image(img)


func _layout_player_aura() -> void:
	if player_sprite == null:
		return
	_ensure_player_aura()
	# 光圈略大于立绘，偏脚下
	var sp := player_sprite.position
	var ss := player_sprite.size
	if player_aura:
		player_aura.position = sp + Vector2(-18, ss.y * 0.42)
		player_aura.size = Vector2(ss.x + 36, ss.y * 0.62)
		player_aura.modulate = Color(1, 1, 1, 0.9)
	if player_ring:
		player_ring.position = sp + Vector2(-10, ss.y * 0.48)
		player_ring.size = Vector2(ss.x + 20, ss.y * 0.50)
		player_ring.modulate = Color(1, 1, 1, 1)


func _process(delta: float) -> void:
	if player_ring == null or not is_instance_valid(player_ring):
		return
	_aura_pulse += delta * 2.2
	var pulse := 0.72 + 0.28 * sin(_aura_pulse)
	player_ring.modulate = Color(1.0, 0.95, 0.7, pulse)
	if player_aura:
		player_aura.modulate = Color(0.75, 0.95, 1.0, 0.55 + 0.2 * sin(_aura_pulse * 0.85))


func _style_battle_panels() -> void:
	# 固定 640x360 安全区，避免按钮/血条互相遮挡或溢出
	if enemy_sprite:
		# 敌方立绘缩小，避免压过 UI
		enemy_sprite.position = Vector2(430, 28)
		enemy_sprite.size = Vector2(160, 140)
	if player_sprite:
		player_sprite.position = Vector2(36, 88)
		player_sprite.size = Vector2(210, 160)
	_layout_player_aura()

	var enemy_panel := get_node_or_null("UI/EnemyPanel") as Control
	if enemy_panel:
		enemy_panel.position = Vector2(10, 8)
		enemy_panel.size = Vector2(290, 56)
	var player_panel := get_node_or_null("UI/PlayerPanel") as Control
	if player_panel:
		player_panel.position = Vector2(326, 196)
		player_panel.size = Vector2(306, 56)
	var log_panel := get_node_or_null("UI/LogPanel") as Control
	if log_panel:
		log_panel.position = Vector2(8, 258)
		log_panel.size = Vector2(310, 94)

	if cmd_box:
		cmd_box.position = Vector2(326, 258)
		cmd_box.size = Vector2(306, 94)
	if move_box:
		move_box.position = Vector2(326, 258)
		move_box.size = Vector2(306, 94)
	if item_box:
		item_box.position = Vector2(326, 258)
		item_box.size = Vector2(306, 94)

	for path in ["UI/EnemyPanel", "UI/PlayerPanel", "UI/LogPanel"]:
		var n := get_node_or_null(path)
		if n == null:
			continue
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.06, 0.09, 0.14, 0.88)
		sb.border_color = Color(0.85, 0.9, 1.0, 0.75)
		sb.set_border_width_all(1)
		sb.set_corner_radius_all(8)
		sb.content_margin_left = 8
		sb.content_margin_right = 8
		sb.content_margin_top = 6
		sb.content_margin_bottom = 6
		n.add_theme_stylebox_override("panel", sb)

	_style_action_buttons()


func _style_action_buttons() -> void:
	var btn_paths: Array = []
	if cmd_box:
		for c in cmd_box.get_children():
			if c is Button:
				btn_paths.append(c)
	if move_box:
		var grid := move_box.get_node_or_null("MoveGrid")
		if grid:
			for c in grid.get_children():
				if c is Button:
					btn_paths.append(c)
		var back := move_box.get_node_or_null("Back")
		if back:
			btn_paths.append(back)
	if item_box:
		for c in item_box.get_children():
			if c is Button:
				btn_paths.append(c)
	for b in btn_paths:
		var btn: Button = b
		btn.clip_text = true
		btn.add_theme_font_size_override("font_size", 12)
		var normal := StyleBoxFlat.new()
		normal.bg_color = Color(0.16, 0.22, 0.34, 0.95)
		normal.border_color = Color(0.55, 0.7, 0.95, 0.9)
		normal.set_border_width_all(1)
		normal.set_corner_radius_all(6)
		normal.content_margin_left = 6
		normal.content_margin_right = 6
		normal.content_margin_top = 4
		normal.content_margin_bottom = 4
		var hover: StyleBoxFlat = normal.duplicate()
		hover.bg_color = Color(0.22, 0.32, 0.48, 1.0)
		var pressed: StyleBoxFlat = normal.duplicate()
		pressed.bg_color = Color(0.12, 0.18, 0.28, 1.0)
		var disabled: StyleBoxFlat = normal.duplicate()
		disabled.bg_color = Color(0.12, 0.12, 0.16, 0.7)
		disabled.border_color = Color(0.35, 0.35, 0.4, 0.6)
		btn.add_theme_stylebox_override("normal", normal)
		btn.add_theme_stylebox_override("hover", hover)
		btn.add_theme_stylebox_override("pressed", pressed)
		btn.add_theme_stylebox_override("disabled", disabled)
		btn.add_theme_color_override("font_color", Color(0.95, 0.97, 1.0, 1.0))
		btn.add_theme_color_override("font_hover_color", Color(1, 1, 1, 1))
		btn.add_theme_color_override("font_pressed_color", Color(0.85, 0.9, 1.0, 1))
		btn.add_theme_color_override("font_disabled_color", Color(0.55, 0.55, 0.6, 1))


func _setup_from_state() -> void:
	var pb: Dictionary = GameState.pending_battle
	is_trainer = str(pb.get("type", "wild")) == "trainer"
	can_catch = not is_trainer
	trainer_name = str(pb.get("trainer_name", ""))
	player_mon = GameState.first_alive()
	if player_mon == null:
		GameState.return_to_world("win")
		return

	if is_trainer:
		enemy_team = pb.get("team", [])
		enemy_index = 0
		_load_enemy_from_team()
	else:
		var sid: String = str(pb.get("species_id", "caterpie"))
		var lv: int = int(pb.get("level", 5))
		enemy_mon = MonsterInstance.new(sid, lv)

	if bg:
		var bgs := ["battle_bg_forest.png", "battle_bg_sand.png", "battle_bg_ice.png", "battle_bg_0.png"]
		var pick: String = bgs[randi() % bgs.size()]
		var path := "res://assets/graphics/%s" % pick
		if ResourceLoader.exists(path):
			bg.texture = load(path)
	_refresh_sprites()
	_refresh_hud()

func _load_enemy_from_team() -> void:
	if enemy_index >= enemy_team.size():
		return
	var e: Dictionary = enemy_team[enemy_index]
	enemy_mon = MonsterInstance.new(str(e.get("species_id", "growlithe")), int(e.get("level", 8)))

func _wire_buttons() -> void:
	%CommandBox/Fight.pressed.connect(_on_fight)
	%CommandBox/Bag.pressed.connect(_on_bag)
	%CommandBox/Team.pressed.connect(_on_team)
	%CommandBox/Run.pressed.connect(_on_run)
	for i in 4:
		var b: Button = move_box.get_node("MoveGrid/Move%d" % i)
		var idx := i
		b.pressed.connect(func(): _choose_move(idx))
	move_box.get_node("Back").pressed.connect(func():
		_show_moves(false)
		_show_commands(true)
		phase = Phase.COMMAND
	)
	%ItemBox/Ball.pressed.connect(func(): _use_ball())
	%ItemBox/Potion.pressed.connect(func(): _use_potion())
	%ItemBox/Back.pressed.connect(func():
		_show_items(false)
		_show_commands(true)
		phase = Phase.COMMAND
	)

func _run_intro() -> void:
	phase = Phase.INTRO
	if is_trainer:
		await _log("%s 要挑战你！" % trainer_name)
		await _log("%s 派出了 %s！" % [trainer_name, enemy_mon.nickname])
	else:
		await _log("野生的 %s 跳了出来！" % enemy_mon.nickname)
	await _log("上吧，%s！" % player_mon.nickname)
	phase = Phase.COMMAND
	_show_commands(true)

func _refresh_sprites() -> void:
	if enemy_mon:
		var esp: SpeciesData = DataDB.get_species(enemy_mon.species_id)
		if esp:
			esp.ensure_textures()
			# 对手：正面
			var etex: Texture2D = DataDB.load_poke_texture("front", esp.sprite_id, esp.id)
			if etex == null:
				etex = esp.front_texture
			enemy_sprite.texture = etex
			enemy_sprite.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			enemy_sprite.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			enemy_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR if DataDB.is_hd_texture(etex) else CanvasItem.TEXTURE_FILTER_NEAREST
	if player_mon:
		var psp: SpeciesData = DataDB.get_species(player_mon.species_id)
		if psp:
			psp.ensure_textures()
			# 我方：必须背面照（原版对战视角），禁止用正面高清顶替
			var ptex: Texture2D = DataDB.load_poke_texture("back", psp.sprite_id, psp.id)
			if ptex == null:
				ptex = psp.back_texture
			if ptex == null:
				# 仅当完全没有背面资源时才退回正面
				ptex = DataDB.load_poke_texture("front", psp.sprite_id, psp.id)
				if ptex == null:
					ptex = psp.front_texture
			player_sprite.texture = ptex
			player_sprite.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			player_sprite.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			player_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR if DataDB.is_hd_texture(ptex) else CanvasItem.TEXTURE_FILTER_NEAREST
			player_sprite.scale = Vector2.ONE
			player_sprite.pivot_offset = Vector2.ZERO
	_layout_player_aura()


func _refresh_hud() -> void:
	if player_mon == null or enemy_mon == null:
		return
	if enemy_info == null or player_info == null or enemy_hp == null or player_hp == null:
		return
	var e_sp = DataDB.get_species(enemy_mon.species_id)
	var p_sp = DataDB.get_species(player_mon.species_id)
	enemy_info.text = "%s  等级%d  [%s]" % [enemy_mon.nickname, enemy_mon.level, DataDB.element_cn(e_sp.element if e_sp else "normal")]
	var exp_need := player_mon.exp_to_next()
	var exp_line := "满级" if exp_need <= 0 else "经验 %d/%d" % [player_mon.exp, exp_need]
	player_info.text = "%s  等级%d  [%s]  %s" % [player_mon.nickname, player_mon.level, DataDB.element_cn(p_sp.element if p_sp else "normal"), exp_line]
	enemy_hp.max_value = enemy_mon.max_hp
	enemy_hp.value = enemy_mon.current_hp
	player_hp.max_value = player_mon.max_hp
	player_hp.value = player_mon.current_hp
	%EnemyHPLabel.text = "%d/%d" % [enemy_mon.current_hp, enemy_mon.max_hp]
	%PlayerHPLabel.text = "%d/%d" % [player_mon.current_hp, player_mon.max_hp]

func _log(text: String) -> void:
	log_label.text = text
	print("[Battle] ", text)
	await get_tree().create_timer(0.85).timeout

func _show_commands(v: bool) -> void:
	cmd_box.visible = v

func _show_moves(v: bool) -> void:
	move_box.visible = v
	if not v:
		return
	for i in 4:
		var b: Button = move_box.get_node("MoveGrid/Move%d" % i)
		if i < player_mon.moves.size():
			var md: MoveData = DataDB.get_move(player_mon.moves[i].id)
			var pp: int = int(player_mon.moves[i].pp)
			var max_pp: int = int(player_mon.moves[i].max_pp)
			b.visible = true
			b.disabled = pp <= 0
			var nm := md.display_name if md else "未知技能"
			b.text = "%s %d/%d" % [nm, pp, max_pp]
		else:
			b.visible = false
			b.text = "—"
	var back_btn := move_box.get_node_or_null("Back")
	if back_btn:
		back_btn.visible = true


func _show_items(v: bool) -> void:
	item_box.visible = v
	if not v:
		return
	_rebuild_battle_items()


func _clear_dyn_item_btns() -> void:
	for b in _dyn_item_btns:
		if is_instance_valid(b):
			b.queue_free()
	_dyn_item_btns.clear()


func _rebuild_battle_items() -> void:
	_clear_dyn_item_btns()
	# 隐藏场景里写死的 Ball/Potion，改成动态列表（含全部球）
	if item_box.has_node("Ball"):
		item_box.get_node("Ball").visible = false
	if item_box.has_node("Potion"):
		item_box.get_node("Potion").visible = false
	var back: Node = item_box.get_node_or_null("Back")

	var ball_ids: Array = ["master_ball", "ultra_ball", "great_ball", "spirit_ball", "poke_ball", "pokeball"]
	for id0 in ball_ids:
		var id := str(id0)
		var cnt := int(GameState.bag.get(id, 0))
		if cnt <= 0:
			continue
		var b := Button.new()
		b.text = "%s x%d" % [DataDB.item_cn(id), cnt]
		b.tooltip_text = DataDB.item_desc(id)
		b.disabled = not can_catch
		var ball_id := id
		b.pressed.connect(func(): _use_ball_id(ball_id))
		item_box.add_child(b)
		if back:
			item_box.move_child(b, back.get_index())
		_dyn_item_btns.append(b)

	var heal_ids: Array = ["full_restore", "max_potion", "hyper_potion", "super_potion", "potion", "full_heal", "revive", "max_revive"]
	for id0 in heal_ids:
		var id2 := str(id0)
		var cnt2 := int(GameState.bag.get(id2, 0))
		if cnt2 <= 0:
			continue
		var hb := Button.new()
		hb.text = "%s x%d" % [DataDB.item_cn(id2), cnt2]
		hb.tooltip_text = DataDB.item_desc(id2)
		var can_heal := true
		if id2 in ["revive", "max_revive"]:
			can_heal = player_mon != null and player_mon.is_fainted()
		elif id2 == "full_heal":
			can_heal = true
		else:
			can_heal = player_mon != null and player_mon.current_hp < player_mon.max_hp
		hb.disabled = not can_heal
		var heal_id := id2
		hb.pressed.connect(func(): _use_battle_heal(heal_id))
		item_box.add_child(hb)
		if back:
			item_box.move_child(hb, back.get_index())
		_dyn_item_btns.append(hb)

	if _dyn_item_btns.is_empty():
		var empty := Label.new()
		empty.text = "没有可用道具"
		item_box.add_child(empty)
		if back:
			item_box.move_child(empty, back.get_index())
		_dyn_item_btns.append(empty)



func _on_fight() -> void:
	if phase != Phase.COMMAND or busy:
		return
	phase = Phase.MOVE_SELECT
	_show_commands(false)
	_show_moves(true)

func _on_bag() -> void:
	if phase != Phase.COMMAND or busy:
		return
	phase = Phase.ITEM_SELECT
	_show_commands(false)
	_show_items(true)

func _on_team() -> void:
	if phase != Phase.COMMAND or busy:
		return
	var can_switch := false
	for m in GameState.party:
		if m is MonsterInstance and m != player_mon and not m.is_fainted():
			can_switch = true
			break
	if not can_switch:
		await _log("没有可换的灵兽！")
		return
	phase = Phase.PARTY_SELECT
	_show_commands(false)
	_show_moves(false)
	_show_items(false)
	_open_party_select(false)


func _on_run() -> void:
	if phase != Phase.COMMAND or busy:
		return
	if is_trainer:
		await _log("训练家战斗不能逃跑！")
		return
	_show_commands(false)
	# 野生战：必定逃跑成功
	await _log("安全地逃跑了！")
	GameState.battle_ended.emit("run")
	GameState.return_to_world("run")

func _choose_move(index: int) -> void:
	if busy or index >= player_mon.moves.size():
		return
	if int(player_mon.moves[index].pp) <= 0:
		return
	_show_moves(false)
	await _resolve_turn_with_move(index)

func _use_ball() -> void:
	_use_ball_id("spirit_ball")


func _use_ball_id(ball_id: String) -> void:
	if not can_catch:
		await _log("这场战斗不能捕捉！")
		return
	if int(GameState.bag.get(ball_id, 0)) <= 0:
		await _log("%s 已经用完了！" % DataDB.item_cn(ball_id))
		return
	if not GameState.use_item(ball_id):
		return
	_show_items(false)
	busy = true
	await _log("%s 扔出了%s！" % [GameState.player_name, DataDB.item_cn(ball_id)])
	var chance := BattleMath.catch_chance(enemy_mon)
	# 球种修正
	match ball_id:
		"great_ball":
			chance = minf(1.0, chance * 1.5)
		"ultra_ball":
			chance = minf(1.0, chance * 2.0)
		"master_ball":
			chance = 1.0
		_:
			pass
	if randf() <= chance:
		await _log("成功！抓住了 %s！" % enemy_mon.nickname)
		var caught := MonsterInstance.new(enemy_mon.species_id, enemy_mon.level)
		caught.current_hp = enemy_mon.current_hp
		var where := GameState.add_monster(caught)
		if where == "party":
			await _log("%s 加入了队伍！" % caught.nickname)
		elif where == "box":
			await _log("队伍已满，%s 被送进仓库！" % caught.nickname)
		else:
			await _log("队伍和仓库都满了，%s 无法收下…" % caught.nickname)
		busy = false
		if not GameState.get_flag("first_battle_done"):
			GameState.set_flag("first_battle_done", true)
		GameState.battle_ended.emit("catch")
		GameState.return_to_world("catch")
		return
	await _log("啊！差一点点就抓住了！")
	await _enemy_turn_only()
	busy = false



func _use_potion() -> void:
	_use_battle_heal("potion")


func _use_battle_heal(item_id: String) -> void:
	if int(GameState.bag.get(item_id, 0)) <= 0:
		return
	if player_mon == null:
		return
	if item_id in ["revive", "max_revive"]:
		if not player_mon.is_fainted():
			await _log("只有濒死时才能用%s！" % DataDB.item_cn(item_id))
			return
	elif item_id != "full_heal" and player_mon.current_hp >= player_mon.max_hp and not player_mon.is_fainted():
		await _log("体力已经满了！")
		return
	if not GameState.use_item(item_id):
		return
	_show_items(false)
	busy = true
	var before := player_mon.current_hp
	match item_id:
		"potion":
			player_mon.current_hp = mini(player_mon.max_hp, player_mon.current_hp + 20)
		"super_potion":
			player_mon.current_hp = mini(player_mon.max_hp, player_mon.current_hp + 50)
		"hyper_potion":
			player_mon.current_hp = mini(player_mon.max_hp, player_mon.current_hp + 120)
		"max_potion", "full_restore":
			player_mon.current_hp = player_mon.max_hp
		"revive":
			player_mon.current_hp = maxi(1, int(player_mon.max_hp / 2))
		"max_revive":
			player_mon.current_hp = player_mon.max_hp
		"full_heal":
			pass
		_:
			player_mon.current_hp = mini(player_mon.max_hp, player_mon.current_hp + 20)
	_refresh_hud()
	var healed := player_mon.current_hp - before
	if healed > 0:
		await _log("%s 回复了 %d 点体力！" % [DataDB.item_cn(item_id), healed])
	else:
		await _log("使用了%s！" % DataDB.item_cn(item_id))
	await _enemy_turn_only()
	busy = false



func _resolve_turn_with_move(player_move_index: int) -> void:
	busy = true
	phase = Phase.ANIM
	player_mon.moves[player_move_index].pp = int(player_mon.moves[player_move_index].pp) - 1

	var enemy_move_index := _ai_pick_move()
	var player_first := player_mon.spe >= enemy_mon.spe

	if player_first:
		await _execute_move(player_mon, enemy_mon, player_move_index, true)
		if enemy_mon.is_fainted():
			await _on_enemy_fainted()
			busy = false
			return
		await _execute_move(enemy_mon, player_mon, enemy_move_index, false)
		if player_mon.is_fainted():
			await _on_player_fainted()
			busy = false
			return
	else:
		await _execute_move(enemy_mon, player_mon, enemy_move_index, false)
		if player_mon.is_fainted():
			await _on_player_fainted()
			busy = false
			return
		await _execute_move(player_mon, enemy_mon, player_move_index, true)
		if enemy_mon.is_fainted():
			await _on_enemy_fainted()
			busy = false
			return

	phase = Phase.COMMAND
	_show_commands(true)
	busy = false

func _enemy_turn_only() -> void:
	busy = true
	phase = Phase.ANIM
	var enemy_move_index := _ai_pick_move()
	await _execute_move(enemy_mon, player_mon, enemy_move_index, false)
	if player_mon.is_fainted():
		await _on_player_fainted()
		busy = false
		return
	phase = Phase.COMMAND
	_show_commands(true)
	busy = false

func _ai_pick_move() -> int:
	if enemy_mon.moves.is_empty():
		return 0
	return randi_range(0, enemy_mon.moves.size() - 1)

func _execute_move(attacker: MonsterInstance, defender: MonsterInstance, move_index: int, is_player: bool) -> void:
	if move_index >= attacker.moves.size():
		return
	var mid: String = attacker.moves[move_index].id
	var md: MoveData = DataDB.get_move(mid)
	if md == null:
		return
	if not is_player:
		# AI 也扣 PP（可忽略）
		attacker.moves[move_index].pp = maxi(0, int(attacker.moves[move_index].pp) - 1)
	await _log("%s 使用了 %s！" % [attacker.nickname, md.display_name])
	var r: Dictionary = BattleMath.calc_damage(attacker, defender, md)
	if r.missed:
		await _log("但是没有命中！")
		return
	if int(r.get("heal_self", 0)) > 0:
		var heal_amt: int = int(r.heal_self)
		attacker.current_hp = mini(attacker.max_hp, attacker.current_hp + heal_amt)
		_refresh_hud()
		await _log("%s 恢复了 %d 点体力！ %s" % [attacker.nickname, heal_amt, str(r.text_extra)])
		return
	defender.current_hp = maxi(0, defender.current_hp - int(r.damage))
	_refresh_hud()
	var msg := "造成了 %d 点伤害！" % int(r.damage)
	if r.critical:
		msg += " 会心一击！"
	if str(r.text_extra) != "":
		msg += " " + str(r.text_extra)
	await _log(msg)

func _on_enemy_fainted() -> void:
	await _log("%s 倒下了！" % enemy_mon.nickname)
	await _award_exp_for(enemy_mon)
	_refresh_hud()

	if is_trainer:
		enemy_index += 1
		if enemy_index < enemy_team.size():
			_load_enemy_from_team()
			_refresh_sprites()
			_refresh_hud()
			await _log("%s 派出了 %s！" % [trainer_name, enemy_mon.nickname])
			phase = Phase.COMMAND
			_show_commands(true)
			return
		await _log("你打败了 %s！" % trainer_name)
		var meta: Dictionary = GameState.pending_battle.get("meta", {})
		var flag := str(meta.get("flag", ""))
		if flag != "":
			GameState.set_flag(flag, true)
		var badge := str(meta.get("badge", ""))
		if badge != "":
			GameState.add_badge(badge)
			await _log("获得了徽章：%s！" % DataDB.badge_cn(badge))
		var monies := int(meta.get("money", 300))
		GameState.add_money(monies)
		GameState.add_item("spirit_ball", 2)
		GameState.add_item("potion", 2)
		await _log("获得奖金 %d！" % monies)
		if not GameState.get_flag("first_battle_done"):
			GameState.set_flag("first_battle_done", true)
		GameState.battle_ended.emit("win")
		GameState.force_save("battle_win")
		GameState.return_to_world("win")
		return

	if not GameState.get_flag("first_battle_done"):
		GameState.set_flag("first_battle_done", true)
	GameState.battle_ended.emit("win")
	GameState.force_save("battle_win")
	GameState.return_to_world("win")


func _award_exp_for(fainted: MonsterInstance) -> void:
	## 野外/训练家对战都给经验：出战宠主经验，其他未倒下队友分享
	if fainted == null or player_mon == null:
		return
	var base_total := BattleMath.exp_for_defeat(fainted, player_mon.level, is_trainer)
	var share_amt := maxi(1, int(round(float(base_total) * 0.5)))
	var logs: Array = player_mon.gain_exp(base_total)
	for line in logs:
		await _log(str(line))
	for mon in GameState.party:
		if mon == null or not (mon is MonsterInstance):
			continue
		if mon == player_mon:
			continue
		if mon.is_fainted():
			continue
		var sl: Array = mon.gain_exp(share_amt)
		for line2 in sl:
			var s := str(line2)
			if ("升级" in s) or ("进化" in s) or ("学会" in s):
				await _log(s)
			elif "经验" in s:
				await _log("%s（队伍分享）" % s)
	GameState.party_changed.emit()
	GameState.force_save("battle_exp")
	# 回大地图后由 map_host 再弹；这里先标记
	GameState.set_meta("pending_move_learn", GameState.party_has_pending_moves())


func _on_player_fainted() -> void:
	await _log("%s 倒下了！" % player_mon.nickname)
	var alive_other := false
	for mon in GameState.party:
		if mon is MonsterInstance and mon != player_mon and not mon.is_fainted():
			alive_other = true
			break
	if alive_other:
		phase = Phase.PARTY_SELECT
		_show_commands(false)
		_show_moves(false)
		_show_items(false)
		_open_party_select(true)
		return
	# 全灭 -> 疗愈所
	await _log("你的灵兽全部倒下了……")
	await _log("回到了疗愈所，恢复了精神。")
	GameState.heal_party()
	GameState.apply_battle_whiteout_return()
	GameState.battle_ended.emit("lose")
	GameState.force_save("battle_lose", false)
	GameState.return_to_world("lose")



func _ensure_party_ui() -> void:
	if party_layer != null and is_instance_valid(party_layer):
		return
	party_layer = CanvasLayer.new()
	party_layer.name = "PartySelectLayer"
	party_layer.layer = 40
	party_layer.visible = false
	add_child(party_layer)

	var root_ctrl := Control.new()
	root_ctrl.name = "PartyRoot"
	root_ctrl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root_ctrl.mouse_filter = Control.MOUSE_FILTER_STOP
	party_layer.add_child(root_ctrl)

	var dim := ColorRect.new()
	dim.name = "Dim"
	dim.color = Color(0.02, 0.04, 0.08, 0.55)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	root_ctrl.add_child(dim)

	party_panel = PanelContainer.new()
	party_panel.name = "PartyPanel"
	party_panel.anchor_left = 0.5
	party_panel.anchor_top = 0.5
	party_panel.anchor_right = 0.5
	party_panel.anchor_bottom = 0.5
	party_panel.offset_left = -230.0
	party_panel.offset_top = -144.0
	party_panel.offset_right = 230.0
	party_panel.offset_bottom = 144.0
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.10, 0.14, 0.22, 0.96)
	sb.border_color = Color(0.85, 0.72, 0.28, 1.0)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(10)
	sb.content_margin_left = 12
	sb.content_margin_right = 12
	sb.content_margin_top = 10
	sb.content_margin_bottom = 10
	party_panel.add_theme_stylebox_override("panel", sb)
	root_ctrl.add_child(party_panel)

	var vbox := VBoxContainer.new()
	vbox.name = "VBox"
	vbox.add_theme_constant_override("separation", 8)
	party_panel.add_child(vbox)

	var head := HBoxContainer.new()
	head.name = "Head"
	vbox.add_child(head)

	party_title = Label.new()
	party_title.name = "Title"
	party_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	party_title.add_theme_font_size_override("font_size", 16)
	party_title.add_theme_color_override("font_color", Color(1, 0.95, 0.75, 1))
	party_title.text = "选择出战灵兽"
	head.add_child(party_title)

	party_cancel_btn = Button.new()
	party_cancel_btn.name = "CancelBtn"
	party_cancel_btn.text = "返回"
	party_cancel_btn.custom_minimum_size = Vector2(72, 28)
	party_cancel_btn.pressed.connect(_on_party_cancel)
	head.add_child(party_cancel_btn)

	var scroll := ScrollContainer.new()
	scroll.name = "Scroll"
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.custom_minimum_size = Vector2(0, 220)
	vbox.add_child(scroll)

	party_list = VBoxContainer.new()
	party_list.name = "List"
	party_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	party_list.add_theme_constant_override("separation", 6)
	scroll.add_child(party_list)


func _show_party(v: bool) -> void:
	if party_layer != null and is_instance_valid(party_layer):
		party_layer.visible = v


func _open_party_select(compulsory: bool) -> void:
	_ensure_party_ui()
	party_compulsory = compulsory
	party_switch_busy = false
	if party_title != null:
		party_title.text = "必须选择下一只灵兽" if compulsory else "选择要派出的灵兽"
	if party_cancel_btn != null:
		party_cancel_btn.visible = not compulsory
		party_cancel_btn.disabled = compulsory
	_rebuild_party_list()
	_show_party(true)


func _rebuild_party_list() -> void:
	if party_list == null:
		return
	for c in party_list.get_children():
		c.queue_free()
	var count: int = mini(6, GameState.party.size())
	for i in range(count):
		var mon = GameState.party[i]
		if mon == null or not (mon is MonsterInstance):
			continue
		party_list.add_child(_make_party_row(mon as MonsterInstance, i))


func _make_party_row(mon: MonsterInstance, index: int) -> Control:
	var wrap := PanelContainer.new()
	var rsb := StyleBoxFlat.new()
	rsb.bg_color = Color(0.14, 0.18, 0.28, 0.9)
	rsb.border_color = Color(0.45, 0.55, 0.75, 0.8)
	rsb.set_border_width_all(1)
	rsb.set_corner_radius_all(6)
	rsb.content_margin_left = 6
	rsb.content_margin_right = 6
	rsb.content_margin_top = 4
	rsb.content_margin_bottom = 4

	var is_cur: bool = mon == player_mon
	var fainted: bool = mon.is_fainted()
	if fainted:
		rsb.bg_color = Color(0.18, 0.12, 0.14, 0.85)
	elif is_cur:
		rsb.border_color = Color(0.95, 0.8, 0.3, 1.0)
	wrap.add_theme_stylebox_override("panel", rsb)

	var row := HBoxContainer.new()
	row.custom_minimum_size = Vector2(0, 44)
	row.add_theme_constant_override("separation", 8)
	wrap.add_child(row)

	var icon := TextureRect.new()
	icon.custom_minimum_size = Vector2(40, 40)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var sp: SpeciesData = DataDB.get_species(mon.species_id)
	if sp != null:
		var tex: Texture2D = DataDB.load_poke_texture("icon", sp.sprite_id, sp.id)
		if tex == null:
			tex = DataDB.load_poke_texture("front", sp.sprite_id, sp.id)
		icon.texture = tex
	row.add_child(icon)

	var mid := VBoxContainer.new()
	mid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(mid)

	var name_l := Label.new()
	var mark := ""
	if is_cur:
		mark = "【战斗中】"
	elif fainted:
		mark = "【倒下】"
	name_l.text = "%s%s  Lv.%d" % [mark, mon.nickname, mon.level]
	name_l.add_theme_font_size_override("font_size", 13)
	mid.add_child(name_l)

	var hp_row := HBoxContainer.new()
	mid.add_child(hp_row)
	var hp_bar := ProgressBar.new()
	hp_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hp_bar.custom_minimum_size = Vector2(120, 12)
	hp_bar.max_value = float(maxi(1, mon.max_hp))
	hp_bar.value = float(clampi(mon.current_hp, 0, mon.max_hp))
	hp_bar.show_percentage = false
	hp_row.add_child(hp_bar)
	var hp_l := Label.new()
	hp_l.text = " %d/%d" % [mon.current_hp, mon.max_hp]
	hp_l.add_theme_font_size_override("font_size", 12)
	hp_row.add_child(hp_l)

	var btn := Button.new()
	btn.custom_minimum_size = Vector2(72, 36)
	if is_cur:
		btn.text = "当前"
		btn.disabled = true
	elif fainted:
		btn.text = "倒下"
		btn.disabled = true
	else:
		btn.text = "出战"
		btn.disabled = false
		var idx: int = index
		btn.pressed.connect(_on_party_choose.bind(idx))
	row.add_child(btn)
	return wrap


func _on_party_cancel() -> void:
	if party_compulsory or party_switch_busy:
		return
	_show_party(false)
	phase = Phase.COMMAND
	_show_commands(true)


func _on_party_choose(index: int) -> void:
	if party_switch_busy:
		return
	if index < 0 or index >= GameState.party.size():
		return
	var mon = GameState.party[index]
	if mon == null or not (mon is MonsterInstance):
		return
	var chosen: MonsterInstance = mon
	if chosen.is_fainted() or chosen == player_mon:
		return
	party_switch_busy = true
	_show_party(false)
	var compulsory: bool = party_compulsory
	party_compulsory = false
	player_mon = chosen
	_refresh_sprites()
	_refresh_hud()
	await _log("上吧，%s！" % player_mon.nickname)
	if compulsory:
		phase = Phase.COMMAND
		busy = false
		party_switch_busy = false
		_show_commands(true)
		return
	busy = false
	party_switch_busy = false
	await _enemy_turn_only()
