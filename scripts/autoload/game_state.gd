## 全局进度：队伍、仓库、背包、图鉴、地图、存档
## 结构参考你的 pygame 灵兽纪元 PlayerState（party/box/seen）
extends Node

signal party_changed
signal bag_changed
signal flags_changed
signal dialogue_requested(lines: Array)
signal battle_ended(result: String)
signal toast_requested(text: String)
signal move_learn_requested

const SAVE_PATH_LEGACY := "user://spirit_beasts_save.json"
var SAVE_PATH := "user://spirit_beasts_save.json"
const MAX_PARTY := 6
const MAX_BOX := 3000
const MAX_BOX_DEV := 9999
const MAP_HOST := "res://scenes/world/map_host.tscn"

# 世界地图虚线指引
var nav_active: bool = false
var nav_dest_map: String = ""
var nav_dest_name: String = ""
var nav_path: Array = []
var nav_target_pos: Vector2 = Vector2.ZERO
var nav_next_hint: String = ""
var nav_poi: String = ""  # starter_prof / healer / gym / flag:xxx / cell:x,y
var nav_dest_cell: Vector2i = Vector2i(-1, -1)
var nav_tile_size: float = 16.0
var nav_step: int = 0  # 路径第几跳（提示用）
var _warp_graph: Dictionary = {}
var _map_pois: Dictionary = {}  # map_id -> {poi_key: Vector2i cell}

var current_account: String = ""
var is_dev_session: bool = false
var _autosave_pending: bool = false
var _autosave_timer: float = 0.0
var _last_autosave_ms: int = 0
var _suppress_save_toast: bool = false
var player_name: String = "小旅"
var money: int = 800
var party: Array = []
var box: Array = []
var bag: Dictionary = {
	"spirit_ball": 8,
	"great_ball": 2,
	"potion": 5,
	"super_potion": 1,
	# 进化道具（自玩便利；也可在商店补充）
	"thunder_stone": 2,
	"fire_stone": 2,
	"water_stone": 2,
	"leaf_stone": 2,
	"moon_stone": 2,
	"sun_stone": 1,
	"shiny_stone": 1,
	"dusk_stone": 1,
	"dawn_stone": 1,
	"ice_stone": 1,
	"linking_cord": 3,
	"friendship_ribbon": 3,
	"level_stone": 8,
	"level_stone_m": 3,
	"level_stone_l": 1,
	"exp_candy_s": 5,
	"exp_candy_m": 2,
	"exp_candy_l": 1,
	"kings_rock": 1,
	"metal_coat": 1,
	"dragon_scale": 1,
	"oval_stone": 1,
}
var flags: Dictionary = {
	"got_starter": false,
	"got_strawberry_gift": false,
	"got_rayquaza_gift": false,
	"beat_gym": false,
	"beat_gym2": false,
	"beat_gym3": false,
	"beat_gym4": false,
	"beat_gym5": false,
	"beat_gym6": false,
	"beat_gym7": false,
	"beat_gym8": false,
	"beat_gym9": false,
	"beat_gym10": false,
	"beat_gym11": false,
	"beat_gym12": false,
	"beat_gym13": false,
	"beat_champ_gate": false,
	"beat_arena_champ": false,
	"beat_trainer_house": false,
	"beat_obsidian": false,
	"intro_done": false,
	"first_battle_done": false,
	"used_heal_tile": false,
	"talked_nurse": false,
	"opened_dex_once": false,
}
var badges: Array = []
var activity: Dictionary = {
	"checkin_day": 0,
	"checkin_last": "",
	"ray_day": 0,
	"ray_last": "",
}
var dex_seen: Dictionary = {}
var dex_caught: Dictionary = {}
var visited_maps: Dictionary = {}

var map_id: String = "dawn_town"
var current_map: String = MAP_HOST
var return_position: Vector2 = Vector2(320, 256)
var spawn_cell: Vector2i = Vector2i(-1, -1)
var encounter_locked: bool = false
var warp_lock_until: int = 0
var map_pixel_size: Vector2 = Vector2(640, 360)
var pending_battle: Dictionary = {}
	## 进战前锁定的大地图站位（出战胜利后原位返回，不随出战过程乱改）
var pre_battle_position: Vector2 = Vector2.ZERO
var pre_battle_map: String = ""
var lock_pre_battle_pos: bool = false
var battle_return_active: bool = false
var battle_return_map: String = ""
var battle_return_pos: Vector2 = Vector2.ZERO
var battle_exit_mode: String = "field"
var last_toast: String = ""

func _ready() -> void:
	battle_ended.connect(_on_battle_ended_autosave)
	randomize()

func has_usable_mon() -> bool:
	for m in party:
		if m is MonsterInstance and not m.is_fainted():
			return true
	return false

func first_alive() -> MonsterInstance:
	for m in party:
		if m is MonsterInstance and not m.is_fainted():
			return m
	return null

func party_has_pending_moves() -> bool:
	for m in party:
		if m is MonsterInstance and m.has_pending_moves():
			return true
	return false


func request_move_learn_ui() -> void:
	if party_has_pending_moves():
		move_learn_requested.emit()


func toast(text: String) -> void:
	last_toast = text
	toast_requested.emit(text)
	print("[Toast] ", text)

## 获得灵兽：队伍满则进仓库（参考 pygame add_monster）

func _process(delta: float) -> void:
	if not _autosave_pending:
		return
	_autosave_timer -= delta
	if _autosave_timer > 0.0:
		return
	_autosave_pending = false
	_autosave_timer = 0.0
	if current_account == "":
		return
	var now := Time.get_ticks_msec()
	if now - _last_autosave_ms < 400:
		# 再等一小会合并写入
		_autosave_pending = true
		_autosave_timer = 0.45
		return
	_last_autosave_ms = now
	save_game(true)


## 重大操作后调用：合并短时间内多次写入，静默存档
func _on_battle_ended_autosave(_result: String) -> void:
	force_save("battle_ended:" + str(_result))


func request_autosave(_reason: String = "") -> void:
	if current_account == "":
		return
	_autosave_pending = true
	# 短延迟合并连续操作（进化+扣道具+旗标等）
	if _autosave_timer <= 0.0:
		_autosave_timer = 0.35


func force_save(_reason: String = "", update_pos_from_player: bool = true) -> void:
	## 交互/战斗等关键节点：立即落盘，避免切场景时延迟存档丢失
	if current_account == "":
		return
	_autosave_pending = false
	_autosave_timer = 0.0
	_last_autosave_ms = Time.get_ticks_msec()
	# 进战锁定站位期间：禁止用战斗场景/其它坐标覆盖大地图归还点
	if battle_exit_mode != "whiteout" and (lock_pre_battle_pos or battle_return_active):
		if battle_return_pos != Vector2.ZERO:
			return_position = battle_return_pos
		elif pre_battle_position != Vector2.ZERO:
			return_position = pre_battle_position
		if battle_return_map != "":
			map_id = battle_return_map
		elif pre_battle_map != "":
			map_id = pre_battle_map
	elif update_pos_from_player:
		var p := get_tree().get_first_node_in_group("player") if get_tree() else null
		if p != null and p is Node2D:
			# 战斗场景里没有大地图玩家时不要乱写
			var sc := str(get_tree().current_scene.scene_file_path) if get_tree() and get_tree().current_scene else ""
			if sc.find("/battle/") < 0:
				return_position = (p as Node2D).global_position
	save_game(true)


func capture_pre_battle_stand() -> void:
	var p := get_tree().get_first_node_in_group("player") if get_tree() else null
	var pos := return_position
	if p != null and p is Node2D:
		var gp: Vector2 = (p as Node2D).global_position
		if gp != Vector2.ZERO:
			pos = gp
	if pos == Vector2.ZERO:
		pos = Vector2(320, 256)
	pre_battle_position = pos
	pre_battle_map = map_id if map_id != "" else "dawn_town"
	return_position = pre_battle_position
	lock_pre_battle_pos = true
	battle_return_active = true
	battle_return_map = pre_battle_map
	battle_return_pos = pre_battle_position
	battle_exit_mode = "field"
	spawn_cell = Vector2i(-1, -1)
	if typeof(pending_battle) == TYPE_DICTIONARY:
		pending_battle["return_map"] = battle_return_map
		pending_battle["return_x"] = battle_return_pos.x
		pending_battle["return_y"] = battle_return_pos.y
	force_save("pre_battle_stand", false)


func clear_pre_battle_stand() -> void:
	lock_pre_battle_pos = false
	pre_battle_position = Vector2.ZERO
	pre_battle_map = ""


func clear_battle_return() -> void:
	battle_return_active = false
	battle_return_map = ""
	battle_return_pos = Vector2.ZERO
	battle_exit_mode = "field"


func apply_battle_field_return() -> void:
	var rmap := battle_return_map
	var rpos := battle_return_pos
	if rmap == "" and pre_battle_map != "":
		rmap = pre_battle_map
	if rpos == Vector2.ZERO and pre_battle_position != Vector2.ZERO:
		rpos = pre_battle_position
	if rmap == "" and typeof(pending_battle) == TYPE_DICTIONARY:
		rmap = str(pending_battle.get("return_map", ""))
		rpos = Vector2(float(pending_battle.get("return_x", rpos.x)), float(pending_battle.get("return_y", rpos.y)))
	if rmap == "":
		rmap = map_id if map_id != "" else "dawn_town"
	if rpos == Vector2.ZERO:
		rpos = return_position if return_position != Vector2.ZERO else Vector2(320, 256)
	map_id = rmap
	return_position = rpos
	spawn_cell = Vector2i(-1, -1)
	battle_exit_mode = "field"
	lock_pre_battle_pos = true
	pre_battle_map = rmap
	pre_battle_position = rpos
	battle_return_active = true
	battle_return_map = rmap
	battle_return_pos = rpos


func apply_battle_whiteout_return() -> void:
	map_id = "dawn_town"
	spawn_cell = Vector2i(10, 12)
	return_position = Vector2.ZERO
	battle_exit_mode = "whiteout"
	lock_pre_battle_pos = false
	pre_battle_position = Vector2.ZERO
	pre_battle_map = ""
	clear_battle_return()


func box_capacity() -> int:
	return MAX_BOX_DEV if is_dev_session else MAX_BOX


func add_monster(mon: MonsterInstance) -> String:
	mark_caught(mon.species_id)
	if party.size() < MAX_PARTY:
		party.append(mon)
		party_changed.emit()
		request_autosave("catch_party")
		return "party"
	if box.size() < box_capacity():
		box.append(mon)
		party_changed.emit()
		request_autosave("catch_box")
		return "box"
	party_changed.emit()
	return "full"


func add_to_party(mon: MonsterInstance) -> bool:
	var where := add_monster(mon)
	return where == "party" or where == "box"

func deposit(party_index: int) -> String:
	if party_index < 0 or party_index >= party.size():
		return "无效"
	if party.size() <= 1:
		return "至少留一只在队伍里"
	if box.size() >= box_capacity():
		return "仓库已满"
	var mon: MonsterInstance = party[party_index]
	party.remove_at(party_index)
	box.append(mon)
	party_changed.emit()
	request_autosave("deposit")
	return "%s 放入仓库" % mon.nickname


func withdraw(box_index: int) -> String:
	if box_index < 0 or box_index >= box.size():
		return "无效"
	if party.size() >= MAX_PARTY:
		return "队伍已满"
	var mon: MonsterInstance = box[box_index]
	box.remove_at(box_index)
	party.append(mon)
	party_changed.emit()
	request_autosave("withdraw")
	return "%s 加入队伍" % mon.nickname

func swap_party_box(pi: int, bi: int) -> String:
	if pi < 0 or pi >= party.size() or bi < 0 or bi >= box.size():
		return "无效"
	var tmp: MonsterInstance = party[pi]
	party[pi] = box[bi]
	box[bi] = tmp
	party_changed.emit()
	return "已交换"

func heal_party() -> void:
	for m in party:
		if m is MonsterInstance:
			m.heal_full()
	party_changed.emit()
	force_save("heal_party")

func add_item(id: String, amount: int = 1) -> void:
	bag[id] = int(bag.get(id, 0)) + amount
	bag_changed.emit()
	request_autosave("add_item")

func use_item(id: String, amount: int = 1) -> bool:
	if int(bag.get(id, 0)) < amount:
		return false
	bag[id] = int(bag[id]) - amount
	if bag[id] <= 0:
		bag.erase(id)
	bag_changed.emit()
	force_save("use_item")
	return true

func add_money(amount: int) -> void:
	if amount == 0:
		return
	money += amount
	if amount != 0:
		request_autosave("money")


func spend_money(amount: int) -> bool:
	if money < amount:
		return false
	money -= amount
	request_autosave("money")
	return true


func set_flag(key: String, value: bool = true) -> void:
	flags[key] = value
	flags_changed.emit()
	# 关键进度旗标自动存
	var major := key.begins_with("beat_") or key.begins_with("got_") or key in [
		"intro_done", "got_starter", "first_battle_done", "opened_dex_once",
		"used_heal_tile", "talked_nurse", "got_strawberry_gift",
	]
	if major:
		request_autosave("flag:" + key)


func get_flag(key: String) -> bool:
	return bool(flags.get(key, false))

func add_badge(id: String) -> void:
	if id not in badges:
		badges.append(id)
		flags_changed.emit()
		request_autosave("badge")

func mark_seen(species_id: String) -> void:
	if species_id != "":
		dex_seen[species_id] = true

func mark_caught(species_id: String) -> void:
	if species_id == "":
		return
	dex_seen[species_id] = true
	dex_caught[species_id] = true

func dex_seen_count() -> int:
	return dex_seen.size()

func dex_caught_count() -> int:
	return dex_caught.size()

func visit_map(id: String) -> void:
	var first := not bool(visited_maps.get(id, false))
	visited_maps[id] = true
	if first:
		flags_changed.emit()
		request_autosave("visit_map")



func clear_navigation() -> void:
	nav_active = false
	nav_dest_map = ""
	nav_dest_name = ""
	nav_path.clear()
	nav_target_pos = Vector2.ZERO
	nav_next_hint = ""
	nav_poi = ""
	nav_dest_cell = Vector2i(-1, -1)
	nav_step = 0

func start_navigation(dest_map: String, dest_name: String = "", poi: String = "", dest_cell: Vector2i = Vector2i(-1, -1)) -> void:
	_ensure_warp_graph()
	nav_dest_map = dest_map
	nav_dest_name = dest_name if dest_name != "" else DataDB.map_cn(dest_map)
	nav_poi = poi
	nav_dest_cell = dest_cell
	nav_path = _bfs_map_path(map_id, dest_map)
	if nav_path.is_empty() and map_id != dest_map:
		toast("找不到通往「%s」的路径" % nav_dest_name)
		clear_navigation()
		return
	nav_active = true
	refresh_navigation_target()
	if map_id == dest_map:
		toast("目标在本区：%s" % nav_next_hint)
	else:
		var hops := maxi(0, nav_path.size() - 1)
		toast("追踪「%s」· 还需经过 %d 处传送 → %s" % [nav_dest_name, hops, nav_next_hint])


func _ensure_warp_graph() -> void:
	# 允许强制重建
	if not _warp_graph.is_empty():
		return
	_rebuild_warp_graph()


func _rebuild_warp_graph() -> void:
	_warp_graph.clear()
	var dir := DirAccess.open("res://data/maps")
	if dir == null:
		return
	dir.list_dir_begin()
	var fn := dir.get_next()
	while fn != "":
		if fn.ends_with(".json") and fn != "index.json":
			var mid := fn.trim_suffix(".json")
			var f := FileAccess.open("res://data/maps/%s" % fn, FileAccess.READ)
			if f:
				var data = JSON.parse_string(f.get_as_text())
				f.close()
				if typeof(data) == TYPE_DICTIONARY:
					var warps: Array = []
					var arr = data.get("warps", [])
					if typeof(arr) == TYPE_ARRAY:
						for w in arr:
							if typeof(w) != TYPE_DICTIONARY:
								continue
							var to_id := str(w.get("to", ""))
							var label := str(w.get("label", "")).strip_edges()
							if label == "" or label == to_id:
								label = "前往" + DataDB.map_cn(to_id)
							warps.append({
								"to": to_id,
								"x": int(w.get("x", 0)),
								"y": int(w.get("y", 0)),
								"tx": int(w.get("tx", 5)),
								"ty": int(w.get("ty", 5)),
								"label": label,
							})
					_warp_graph[mid] = warps
					# 缓存 POI
					_cache_map_pois(mid, data)
		fn = dir.get_next()
	dir.list_dir_end()


func _cache_map_pois(mid: String, data: Dictionary) -> void:
	var pois: Dictionary = {}
	var tile := float(data.get("tile_size", data.get("tile", 16)))
	for n in data.get("npcs", []):
		if typeof(n) != TYPE_DICTIONARY:
			continue
		var cell := Vector2i(int(n.get("x", 0)), int(n.get("y", 0)))
		var kind := str(n.get("kind", "talk"))
		var nm := str(n.get("name", ""))
		if kind != "":
			pois[kind] = cell
		if nm != "":
			pois["name:" + nm] = cell
		if kind == "starter_prof":
			pois["professor"] = cell
		if kind == "healer":
			pois["nurse"] = cell
	for n in data.get("trainers", []):
		if typeof(n) != TYPE_DICTIONARY:
			continue
		var cell2 := Vector2i(int(n.get("x", 0)), int(n.get("y", 0)))
		var kind2 := str(n.get("kind", "trainer"))
		var flag := str(n.get("flag", ""))
		var nm2 := str(n.get("name", ""))
		if kind2 == "gym" or bool(n.get("is_gym", false)):
			pois["gym"] = cell2
		if flag != "":
			pois["flag:" + flag] = cell2
		if nm2 != "":
			pois["name:" + nm2] = cell2
		pois["trainer"] = cell2
	# 出生点
	var ps = data.get("player_start", data.get("start", null))
	if typeof(ps) == TYPE_ARRAY and ps.size() >= 2:
		pois["start"] = Vector2i(int(ps[0]), int(ps[1]))
	pois["__tile"] = Vector2i(int(tile), 0)
	_map_pois[mid] = pois


func _bfs_map_path(src: String, dst: String) -> Array:
	_ensure_warp_graph()
	if src == dst:
		return [src]
	# 记录来边，便于还原
	var q: Array = [src]
	var prev: Dictionary = {src: ""}
	var prev_edge: Dictionary = {}
	var qi := 0
	while qi < q.size():
		var cur: String = str(q[qi])
		qi += 1
		var edges: Array = _warp_graph.get(cur, [])
		# 同目标去重，保留坐标（多格传送）
		for e in edges:
			var to_id := str(e.get("to", ""))
			if to_id == "" or prev.has(to_id):
				continue
			prev[to_id] = cur
			prev_edge[to_id] = e
			if to_id == dst:
				var path: Array = [dst]
				var p := dst
				while str(prev.get(p, "")) != "":
					p = str(prev[p])
					path.push_front(p)
				return path
			q.append(to_id)
	return []


func _player_pos_guess() -> Vector2:
	# 优先真实玩家节点
	var tree := get_tree()
	if tree:
		var player := tree.get_first_node_in_group("player")
		if player and player is Node2D:
			return (player as Node2D).global_position
	if return_position != Vector2.ZERO:
		return return_position
	return map_pixel_size * 0.5


func _cell_to_world(cell: Vector2i, tile: float = -1.0) -> Vector2:
	var t := tile if tile > 0.0 else nav_tile_size
	if t <= 0.0:
		t = 16.0
	return Vector2((float(cell.x) + 0.5) * t, (float(cell.y) + 0.5) * t)


func _resolve_poi_cell(mid: String, poi: String) -> Vector2i:
	if poi == "" and nav_dest_cell.x >= 0:
		return nav_dest_cell
	_ensure_warp_graph()
	if not _map_pois.has(mid):
		# 懒加载单图
		var path := "res://data/maps/%s.json" % mid
		if FileAccess.file_exists(path):
			var f := FileAccess.open(path, FileAccess.READ)
			var data = JSON.parse_string(f.get_as_text())
			f.close()
			if typeof(data) == TYPE_DICTIONARY:
				_cache_map_pois(mid, data)
	var pois: Dictionary = _map_pois.get(mid, {})
	if poi != "":
		if pois.has(poi):
			return pois[poi]
		# 别名
		var aliases := {
			"prof": "starter_prof",
			"professor": "starter_prof",
			"博士": "starter_prof",
			"heal": "healer",
			"nurse": "healer",
			"gym_leader": "gym",
			"馆主": "gym",
		}
		var a := str(aliases.get(poi, ""))
		if a != "" and pois.has(a):
			return pois[a]
		if poi.begins_with("cell:"):
			var parts := poi.trim_prefix("cell:").split(",")
			if parts.size() >= 2:
				return Vector2i(int(parts[0]), int(parts[1]))
		if poi.begins_with("name:") and pois.has(poi):
			return pois[poi]
	if nav_dest_cell.x >= 0:
		return nav_dest_cell
	if pois.has("start"):
		return pois["start"]
	return Vector2i(-1, -1)


func _pick_nearest_warp(edges: Array, next_map: String, from_pos: Vector2, tile: float) -> Dictionary:
	var candidates: Array = []
	for e in edges:
		if str(e.get("to", "")) == next_map:
			candidates.append(e)
	if candidates.is_empty():
		# 次优：任意在剩余路径上的出口
		for e in edges:
			if str(e.get("to", "")) in nav_path:
				candidates.append(e)
	if candidates.is_empty():
		return {}
	var best: Dictionary = candidates[0]
	var best_d := INF
	for e in candidates:
		var wp := _cell_to_world(Vector2i(int(e.get("x", 0)), int(e.get("y", 0))), tile)
		var d := from_pos.distance_squared_to(wp)
		if d < best_d:
			best_d = d
			best = e
	return best


func refresh_navigation_target() -> void:
	if not nav_active:
		return
	_ensure_warp_graph()
	var tile := nav_tile_size if nav_tile_size > 0.0 else 16.0
	var from_pos := _player_pos_guess()

	if map_id == nav_dest_map:
		var cell := _resolve_poi_cell(map_id, nav_poi)
		if cell.x >= 0:
			nav_target_pos = _cell_to_world(cell, tile)
			if nav_poi != "":
				nav_next_hint = "目标就在附近（%s）" % _poi_hint_name(nav_poi)
			else:
				nav_next_hint = "目标点"
		else:
			# 无 POI：指向地图中较近的有意义点（出生点）
			var c2 := _resolve_poi_cell(map_id, "start")
			if c2.x >= 0:
				nav_target_pos = _cell_to_world(c2, tile)
			else:
				nav_target_pos = from_pos + Vector2(0, -48)
			nav_next_hint = "已在「%s」" % nav_dest_name
		nav_step = maxi(0, nav_path.size() - 1)
		return

	nav_path = _bfs_map_path(map_id, nav_dest_map)
	if nav_path.size() < 2:
		nav_next_hint = "无连通路径"
		nav_target_pos = Vector2.ZERO
		return
	var next_map := str(nav_path[1])
	var edges: Array = _warp_graph.get(map_id, [])
	var best: Dictionary = _pick_nearest_warp(edges, next_map, from_pos, tile)
	if best.is_empty():
		nav_target_pos = Vector2.ZERO
		nav_next_hint = "前往 " + DataDB.map_cn(next_map)
		return
	nav_target_pos = _cell_to_world(Vector2i(int(best.get("x", 0)), int(best.get("y", 0))), tile)
	var hops_left := nav_path.size() - 1
	nav_step = hops_left
	var label := str(best.get("label", ""))
	if label == "":
		label = "出口 → " + DataDB.map_cn(next_map)
	# 精确提示：下一站中文名 + 剩余跳数
	nav_next_hint = "%s（下一站：%s，剩余 %d 站）" % [label, DataDB.map_cn(next_map), hops_left]


func _poi_hint_name(poi: String) -> String:
	match poi:
		"starter_prof", "professor", "prof":
			return "博士"
		"healer", "nurse", "heal":
			return "看护员"
		"gym", "gym_leader":
			return "道馆馆主"
		"pc":
			return "仓库终端"
		"seller":
			return "商人"
		_:
			if poi.begins_with("flag:"):
				return "任务训练家"
			if poi.begins_with("name:"):
				return poi.trim_prefix("name:")
			return poi


func party_can_surf() -> bool:
	## 简易冲浪：队伍中有水系 / 飞行系 / 龙系 或 已学会冲浪类技能 即可过水
	for m in party:
		if m == null:
			continue
		if int(m.current_hp) <= 0:
			continue
		var sp: SpeciesData = DataDB.get_species(str(m.species_id))
		if sp:
			var e1 := str(sp.element).to_lower()
			var e2 := str(sp.element2).to_lower()
			for e in [e1, e2]:
				if e in ["water", "flying", "dragon", "水", "飞行", "龙"]:
					return true
		# 技能名兜底
		for mv in m.moves:
			var mid := str(mv.get("id", "")).to_lower()
			if mid in ["surf", "dive", "waterfall", "aqua_jet", "fly", "海浪", "冲浪"]:
				return true
	return false


func go_to_map(id: String, cell: Vector2i = Vector2i(-1, -1)) -> void:
	# 防止 physics 回调里直接切场景导致卡死/传不进去
	map_id = id
	spawn_cell = cell
	visit_map(id)
	current_map = MAP_HOST
	encounter_locked = false
	# 抵达后短暂禁止再触发传送，避免来回弹
	warp_lock_until = Time.get_ticks_msec() + 700
	call_deferred("_deferred_change_map")
	call_deferred("refresh_navigation_target")

func _deferred_change_map() -> void:
	request_autosave("map")
	var tree := get_tree()
	if tree:
		tree.change_scene_to_file(MAP_HOST)

func can_warp() -> bool:
	return Time.get_ticks_msec() >= warp_lock_until

func start_wild_battle(species_id: String, level: int) -> void:
	if encounter_locked or not has_usable_mon():
		return
	mark_seen(species_id)
	pending_battle = {"type": "wild", "species_id": species_id, "level": level, "trainer_name": ""}
	encounter_locked = true
	# 进战前锁定站位并立即存档（出战仍回此处）
	capture_pre_battle_stand()
	AudioBus.play_bgm("battle")
	get_tree().change_scene_to_file("res://scenes/battle/battle.tscn")

func start_trainer_battle(trainer_name: String, team: Array, meta: Dictionary = {}) -> void:
	if encounter_locked or not has_usable_mon():
		return
	for t in team:
		if typeof(t) == TYPE_DICTIONARY:
			mark_seen(str(t.get("species_id", "")))
	pending_battle = {
		"type": "trainer",
		"trainer_name": trainer_name,
		"team": team,
		"meta": meta,
	}
	encounter_locked = true
	capture_pre_battle_stand()
	AudioBus.play_bgm("battle")
	get_tree().change_scene_to_file("res://scenes/battle/battle.tscn")

func return_to_world(result: String = "win") -> void:
	encounter_locked = false
	warp_lock_until = Time.get_ticks_msec() + 400
	var mode := battle_exit_mode
	if result in ["lose", "whiteout"]:
		mode = "whiteout"
	elif result in ["win", "run", "catch", "field"]:
		mode = "field"
	if mode == "whiteout":
		apply_battle_whiteout_return()
	else:
		apply_battle_field_return()
	pending_battle.clear()
	force_save("return_world:" + str(result), false)
	AudioBus.play_bgm("overworld")
	get_tree().change_scene_to_file(MAP_HOST)



## —— 任务引导 ——
func current_quest() -> Dictionary:
	var list: Array = _quest_defs()
	var total := list.size()
	for i in total:
		var q: Dictionary = list[i]
		var qid := str(q.get("id", ""))
		if not _quest_done(qid):
			var out := q.duplicate(true)
			out["index"] = i
			out["total"] = total
			out["status"] = "进行中"
			return out
	return {}

func _quest_done(qid: String) -> bool:
	match qid:
		"ch1_talk_prof":
			return get_flag("got_starter")
		"ch1_first_battle":
			return get_flag("first_battle_done")
		"ch1_heal":
			return get_flag("used_heal_tile") or get_flag("talked_nurse")
		"ch1_dex":
			return get_flag("opened_dex_once") or dex_seen_count() >= 3
		"ch2_trainer_house":
			return get_flag("beat_trainer_house")
		"ch2_explore":
			return visited_maps.size() >= 4
		"ch3_gym1":
			return get_flag("beat_gym") or badges.size() >= 1
		"ch3_gym2":
			return badges.size() >= 2 or get_flag("beat_gym2")
		"ch3_gym3":
			return badges.size() >= 3 or get_flag("beat_gym3")
		"ch4_more_gyms":
			return badges.size() >= 6
		"ch5_champ":
			return get_flag("beat_champ_gate") or get_flag("beat_arena_champ")
		"ch6_legend":
			return get_flag("got_strawberry_gift") or dex_caught_count() >= 30
		_:
			return get_flag(qid)

func _quest_defs() -> Array:
	return [
		{
			"id": "ch1_talk_prof",
			"chapter": "第一章 · 启程",
			"region": "中部 · 晨曦镇",
			"title": "与博士·青木对话",
			"desc": "找到博士领取初始伙伴，正式开始旅行。",
			"hint": "博士在镇中道路附近。走近按 Z（或点击对话）交谈。",
			"target_map": "dawn_town",
			"poi": "starter_prof",
		},
		{
			"id": "ch1_first_battle",
			"chapter": "第一章 · 启程",
			"region": "中部 · 晨曦镇 / 草丛",
			"title": "完成首次对战",
			"desc": "走进深色草丛遭遇野生宝可梦，练习选择技能与道具。",
			"hint": "战斗中点技能即可出手；也可用背包里的伤药/灵球。",
			"target_map": "dawn_town",
			"poi": "start",
		},
		{
			"id": "ch1_heal",
			"chapter": "第一章 · 启程",
			"region": "中部 · 晨曦镇",
			"title": "恢复宝可梦",
			"desc": "踩上粉色回复点，或与看护员对话，把队伍恢复到最佳状态。",
			"hint": "地图粉砖/看护员都可恢复。养成战斗后回血的习惯。",
			"target_map": "dawn_town",
			"poi": "healer",
		},
		{
			"id": "ch1_dex",
			"chapter": "第一章 · 启程",
			"region": "任意地点",
			"title": "打开宝可梦图鉴",
			"desc": "按 P 或点右下角入口打开图鉴，查看介绍与进化条件。",
			"hint": "未收服也能查看资料；图标会偏暗。遇敌会自动登记“见过”。",
			"target_map": "dawn_town",
			"poi": "pc",
		},
		{
			"id": "ch2_trainer_house",
			"chapter": "第二章 · 试炼",
			"region": "中部 · 训练家之家",
			"title": "挑战训练家之家",
			"desc": "从晨曦镇前往训练家之家，战胜精英候补（会点亮主线标记）。",
			"hint": "可点左侧「追踪」开启虚线箭头。馆内可恢复与补给。",
			"target_map": "trainer_house",
			"poi": "flag:beat_trainer_house",
		},
		{
			"id": "ch2_explore",
			"chapter": "第二章 · 试炼",
			"region": "周边地区",
			"title": "探索至少 4 个地点",
			"desc": "拜访森林、海滩、岩途等，熟悉传送点与世界地图。",
			"hint": "按 N 打开世界地图，点选地点后可自动指引路线。",
			"target_map": "stone_route",
			"poi": "start",
		},
		{
			"id": "ch3_gym1",
			"chapter": "第三章 · 道馆之路",
			"region": "晨曦镇道馆",
			"title": "获得第 1 枚徽章",
			"desc": "挑战岩火馆主·赤岩并获胜，取得第一枚徽章。",
			"hint": "馆主在晨曦镇。对话开战；建议先恢复并提升等级。",
			"target_map": "dawn_town",
			"poi": "gym",
		},
		{
			"id": "ch3_gym2",
			"chapter": "第三章 · 道馆之路",
			"region": "各地区道馆",
			"title": "获得第 2 枚徽章",
			"desc": "前往其他城镇挑战第二位馆主。",
			"hint": "分布界面(V)可查看各地道馆与野生分布。",
			"target_map": "lake_haven",
			"poi": "gym",
		},
		{
			"id": "ch3_gym3",
			"chapter": "第三章 · 道馆之路",
			"region": "各地区道馆",
			"title": "获得第 3 枚徽章",
			"desc": "集齐三枚徽章后，更强路线与传说线索会更清晰。",
			"hint": "记得回回复点补状态，在仓库调整队伍与配招。",
			"target_map": "star_harbor",
			"poi": "gym",
		},
		{
			"id": "ch4_more_gyms",
			"chapter": "第四章 · 强者集结",
			"region": "全境",
			"title": "集齐 6 枚徽章",
			"desc": "挑战更多馆主，为冠军之路做准备。",
			"hint": "升级石可加速练级；图鉴可查进化条件与介绍。",
			"target_map": "victory_road",
			"poi": "gym",
		},
		{
			"id": "ch5_champ",
			"chapter": "第五章 · 冠军试炼",
			"region": "冠军门前 / 竞技场",
			"title": "挑战冠军关卡",
			"desc": "前往冠军门前或对战竞技场，证明自己的实力。",
			"hint": "世界地图搜索「冠军」；进门前先找医护恢复。",
			"target_map": "champ_gate",
			"poi": "gym",
		},
		{
			"id": "ch6_legend",
			"chapter": "终章 · 传说与旅途",
			"region": "全境 / 活动",
			"title": "传说与收集",
			"desc": "领取草莓熊赠礼，或继续收服图鉴物种（目标 30 种）。",
			"hint": "右上角圆形入口：草莓熊的赠礼（三选一，仅一次）。",
			"target_map": "dawn_town",
			"poi": "start",
		},
	]



func today_date_key() -> String:
	var d: Dictionary = Time.get_datetime_dict_from_system()
	return "%04d-%02d-%02d" % [int(d.get("year", 2000)), int(d.get("month", 1)), int(d.get("day", 1))]


func activity_can_checkin(kind: String = "checkin") -> bool:
	_ensure_activity()
	var day_key := "checkin_day" if kind == "checkin" else "ray_day"
	var last_key := "checkin_last" if kind == "checkin" else "ray_last"
	var day := int(activity.get(day_key, 0))
	if day >= 7:
		return false
	return str(activity.get(last_key, "")) != today_date_key()


func activity_day(kind: String = "checkin") -> int:
	_ensure_activity()
	if kind == "ray":
		return int(activity.get("ray_day", 0))
	return int(activity.get("checkin_day", 0))


func _ensure_activity() -> void:
	if typeof(activity) != TYPE_DICTIONARY:
		activity = {}
	if not activity.has("checkin_day"):
		activity["checkin_day"] = 0
	if not activity.has("checkin_last"):
		activity["checkin_last"] = ""
	if not activity.has("ray_day"):
		activity["ray_day"] = 0
	if not activity.has("ray_last"):
		activity["ray_last"] = ""


func claim_checkin() -> Dictionary:
	## 七天签到：返回 {ok, day, rewards:[{id,count}], msg}
	_ensure_activity()
	if int(activity.get("checkin_day", 0)) >= 7:
		return {"ok": false, "msg": "本轮七天签到已全部领完啦～"}
	if str(activity.get("checkin_last", "")) == today_date_key():
		return {"ok": false, "msg": "今天已经签到过了，明天再来吧！"}
	var day := int(activity.get("checkin_day", 0)) + 1
	var table := {
		1: [["potion", 5], ["exp_candy_s", 3], ["spirit_ball", 3]],
		2: [["super_potion", 3], ["level_stone", 2], ["great_ball", 2]],
		3: [["level_stone", 3], ["exp_candy_m", 3], ["potion", 5]],
		4: [["level_stone_m", 2], ["hyper_potion", 2], ["exp_candy_m", 2]],
		5: [["level_stone_m", 2], ["exp_candy_l", 2], ["full_heal", 2]],
		6: [["level_stone_l", 1], ["rare_candy", 2], ["super_potion", 3]],
		7: [["level_stone_l", 2], ["rare_candy", 3], ["full_restore", 2], ["ultra_ball", 3]],
	}
	var rewards: Array = table.get(day, [["potion", 1]])
	for r in rewards:
		add_item(str(r[0]), int(r[1]))
	activity["checkin_day"] = day
	activity["checkin_last"] = today_date_key()
	flags_changed.emit()
	bag_changed.emit()
	request_autosave("activity")
	return {"ok": true, "day": day, "rewards": rewards, "msg": "第 %d 天签到成功！" % day}


func claim_ray_checkin() -> Dictionary:
	## 七天送裂空座
	_ensure_activity()
	if int(activity.get("ray_day", 0)) >= 7 or get_flag("got_rayquaza_gift"):
		return {"ok": false, "msg": "裂空座活动已领完～"}
	if str(activity.get("ray_last", "")) == today_date_key():
		return {"ok": false, "msg": "今天的裂空座签到已经打过卡了！"}
	var day := int(activity.get("ray_day", 0)) + 1
	var rewards: Array = []
	var mon_name := ""
	match day:
		1:
			rewards = [["exp_candy_s", 2], ["potion", 3]]
		2:
			rewards = [["exp_candy_m", 2], ["level_stone", 1]]
		3:
			rewards = [["level_stone", 2], ["great_ball", 2]]
		4:
			rewards = [["exp_candy_l", 1], ["level_stone_m", 1]]
		5:
			rewards = [["level_stone_m", 2], ["super_potion", 3]]
		6:
			rewards = [["rare_candy", 1], ["level_stone_l", 1]]
		7:
			rewards = [["rare_candy", 2], ["level_stone_l", 1]]
			var mon := MonsterInstance.new("rayquaza", 1)
			var place := add_monster(mon)
			mon_name = mon.nickname
			set_flag("got_rayquaza_gift", true)
			rewards.append(["__mon__", mon_name, place])
		_:
			rewards = [["potion", 1]]
	for r in rewards:
		if str(r[0]).begins_with("__"):
			continue
		add_item(str(r[0]), int(r[1]))
	activity["ray_day"] = day
	activity["ray_last"] = today_date_key()
	flags_changed.emit()
	bag_changed.emit()
	var msg := "裂空座签到第 %d 天！" % day
	if day >= 7 and mon_name != "":
		msg = "第 7 天大奖：裂空座 %s 已送达！" % mon_name
	request_autosave("activity")
	return {"ok": true, "day": day, "rewards": rewards, "msg": msg, "mon_name": mon_name}



func set_account_session(user: String, is_dev: bool = false) -> void:
	current_account = user.strip_edges()
	# 开发者权限以账号为准（你的开发者号正式包也可用）；is_dev 参数兼容旧调用
	is_dev_session = AccountDB.is_dev_account(current_account) or is_dev
	SAVE_PATH = _save_path_for(current_account)
	if current_account != "":
		player_name = current_account


func _save_path_for(user: String) -> String:
	var u := user.strip_edges()
	if u == "":
		return SAVE_PATH_LEGACY
	# 简单清洗文件名
	var safe := u.replace("/", "_").replace("\\", "_").replace(":", "_")
	return "user://saves/%s.json" % safe


func has_account_save(user: String = "") -> bool:
	var u := user if user != "" else current_account
	var path := _save_path_for(u)
	if FileAccess.file_exists(path):
		return true
	# 兼容旧单机存档：仅当当前无账号体系时
	if u == "" and FileAccess.file_exists(SAVE_PATH_LEGACY):
		return true
	return false


func clear_account_session() -> void:
	current_account = ""
	is_dev_session = false
	SAVE_PATH = SAVE_PATH_LEGACY
	# logout clears session progress to avoid cross-account leak
	party.clear()
	box.clear()
	money = 800
	flags.clear()
	dex_seen.clear()
	dex_caught.clear()
	player_name = "小旅"

func _ensure_save_dir() -> void:
	var dir := DirAccess.open("user://")
	if dir and not dir.dir_exists("saves"):
		dir.make_dir("saves")


func apply_developer_kit() -> void:
	## 开发者账号：全图鉴入仓库 + 全道具海量 + 高金钱
	is_dev_session = true
	money = 99999999
	# 全道具
	var item_ids: Array = [
		"spirit_ball", "poke_ball", "pokeball", "great_ball", "ultra_ball", "master_ball",
		"potion", "super_potion", "hyper_potion", "max_potion", "full_heal", "full_restore",
		"revive", "max_revive", "antidote", "awakening", "burn_heal", "ice_heal", "paralyze_heal",
		"level_stone", "level_stone_m", "level_stone_l",
		"exp_candy_s", "exp_candy_m", "exp_candy_l", "rare_candy",
		"repel", "escape_rope",
	]
	for k in DataDB.EVO_ITEM_CN.keys():
		if str(k) not in item_ids:
			item_ids.append(str(k))
	bag.clear()
	for id in item_ids:
		bag[str(id)] = 9999
	# 全图鉴进仓库（等级 50 方便测试）
	box.clear()
	dex_seen.clear()
	dex_caught.clear()
	var ids: Array = DataDB.species.keys()
	ids.sort()
	for sid in ids:
		var sid_s := str(sid)
		mark_caught(sid_s)
		var mon := MonsterInstance.new(sid_s, 50)
		if mon:
			box.append(mon)
	# 队伍放三只御三家方便开打
	party.clear()
	for starter in ["bulbasaur", "charmander", "squirtle"]:
		if DataDB.get_species(starter):
			var m2 := MonsterInstance.new(starter, 50)
			party.append(m2)
			mark_caught(starter)
	# 关键关键旗标，避免卡新手
	set_flag("got_starter", true)
	set_flag("intro_done", true)
	set_flag("first_battle_done", true)
	set_flag("opened_dex_once", true)
	set_flag("used_heal_tile", true)
	set_flag("talked_nurse", true)
	party_changed.emit()
	bag_changed.emit()
	flags_changed.emit()
	toast("开发者权限已启用：全图鉴仓库 + 海量道具")


func save_game(silent: bool = false) -> void:
	_ensure_save_dir()
	if current_account != "":
		SAVE_PATH = _save_path_for(current_account)
	var data := {
		"account": current_account,
		"is_dev": is_dev_session,
		"player_name": player_name,
		"money": money,
		"bag": bag,
		"flags": flags,
		"badges": badges,
		"dex_seen": dex_seen,
		"dex_caught": dex_caught,
		"visited_maps": visited_maps,
		"map_id": map_id,
		"current_map": current_map,
		"return_position": {"x": return_position.x, "y": return_position.y},
		"battle_return_active": battle_return_active,
		"battle_return_map": battle_return_map,
		"battle_return_pos": {"x": battle_return_pos.x, "y": battle_return_pos.y},
		"battle_exit_mode": battle_exit_mode,
		"lock_pre_battle_pos": lock_pre_battle_pos,
		"pre_battle_map": pre_battle_map,
		"pre_battle_position": {"x": pre_battle_position.x, "y": pre_battle_position.y},
		"activity": activity,
		"party": [],
		"box": [],
	}
	for m in party:
		if m is MonsterInstance:
			data.party.append(m.to_dict())
	for m in box:
		if m is MonsterInstance:
			data.box.append(m.to_dict())
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(data, "	"))
		if not silent and not _suppress_save_toast:
			toast("已存档")

func load_game() -> bool:
	if current_account != "":
		SAVE_PATH = _save_path_for(current_account)
	if not FileAccess.file_exists(SAVE_PATH):
		# 兼容旧档：无账号时读 legacy
		if current_account == "" and FileAccess.file_exists(SAVE_PATH_LEGACY):
			SAVE_PATH = SAVE_PATH_LEGACY
		else:
			return false
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f == null:
		return false
	var parsed = JSON.parse_string(f.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		return false
	var data: Dictionary = parsed
	player_name = str(data.get("player_name", player_name))
	is_dev_session = AccountDB.is_dev_account(current_account) or bool(data.get("is_dev", false))
	if str(data.get("account", "")) != "" and current_account == "":
		current_account = str(data.get("account"))
	money = int(data.get("money", money))
	bag = data.get("bag", bag)
	activity = data.get("activity", activity)
	_ensure_activity()
	# 旧存档补齐进化道具（不覆盖已有数量）
	var evo_defaults := {
		"thunder_stone": 2, "fire_stone": 2, "water_stone": 2, "leaf_stone": 2,
		"moon_stone": 2, "sun_stone": 1, "shiny_stone": 1, "dusk_stone": 1,
		"dawn_stone": 1, "ice_stone": 1, "linking_cord": 3, "friendship_ribbon": 3,
		"kings_rock": 1, "metal_coat": 1, "dragon_scale": 1, "oval_stone": 1,
		"up_grade": 1, "dubious_disc": 1, "protector": 1, "electirizer": 1,
		"magmarizer": 1, "reaper_cloth": 1, "prism_scale": 1, "sachet": 1,
		"whipped_dream": 1,
	}
	for ek in evo_defaults.keys():
		if not bag.has(ek):
			bag[ek] = int(evo_defaults[ek])
	var level_defaults := {
		"level_stone": 8, "level_stone_m": 3, "level_stone_l": 1,
		"exp_candy_s": 5, "exp_candy_m": 2, "exp_candy_l": 1,
	}
	for lk in level_defaults.keys():
		if not bag.has(lk):
			bag[lk] = int(level_defaults[lk])
	flags = data.get("flags", flags)
	badges = data.get("badges", [])
	dex_seen = data.get("dex_seen", {})
	dex_caught = data.get("dex_caught", {})
	visited_maps = data.get("visited_maps", {})
	map_id = str(data.get("map_id", "dawn_town"))
	current_map = MAP_HOST
	var rp: Dictionary = data.get("return_position", {})
	return_position = Vector2(float(rp.get("x", 320)), float(rp.get("y", 256)))
	battle_return_active = bool(data.get("battle_return_active", false))
	battle_return_map = str(data.get("battle_return_map", ""))
	var brp: Dictionary = data.get("battle_return_pos", {})
	battle_return_pos = Vector2(float(brp.get("x", 0)), float(brp.get("y", 0)))
	battle_exit_mode = str(data.get("battle_exit_mode", "field"))
	lock_pre_battle_pos = bool(data.get("lock_pre_battle_pos", false))
	pre_battle_map = str(data.get("pre_battle_map", ""))
	var pbp: Dictionary = data.get("pre_battle_position", {})
	pre_battle_position = Vector2(float(pbp.get("x", 0)), float(pbp.get("y", 0)))
	if battle_return_active and battle_return_map != "" and battle_return_pos != Vector2.ZERO:
		map_id = battle_return_map
		return_position = battle_return_pos
	party.clear()
	box.clear()
	for pd in data.get("party", []):
		party.append(MonsterInstance.from_dict(pd))
	for pd in data.get("box", []):
		box.append(MonsterInstance.from_dict(pd))
	party_changed.emit()
	bag_changed.emit()
	return true

func new_game() -> void:
	player_name = "小旅"
	money = 800
	party.clear()
	box.clear()
	bag = {
		"spirit_ball": 8,
		"great_ball": 2,
		"potion": 5,
		"super_potion": 1,
		"thunder_stone": 2,
		"fire_stone": 2,
		"water_stone": 2,
		"leaf_stone": 2,
		"moon_stone": 2,
		"sun_stone": 1,
		"shiny_stone": 1,
		"dusk_stone": 1,
		"dawn_stone": 1,
		"ice_stone": 1,
		"linking_cord": 3,
		"friendship_ribbon": 3,
	"level_stone": 8,
	"level_stone_m": 3,
	"level_stone_l": 1,
	"exp_candy_s": 5,
	"exp_candy_m": 2,
	"exp_candy_l": 1,
		"kings_rock": 1,
		"metal_coat": 1,
		"dragon_scale": 1,
		"oval_stone": 1,
	}
	flags = {"got_starter": false, "got_strawberry_gift": false, "got_rayquaza_gift": false, "beat_gym": false, "beat_gym2": false,
	"beat_gym3": false,
	"beat_gym4": false,
	"beat_gym5": false,
	"beat_gym6": false,
	"beat_gym7": false,
	"beat_gym8": false,
	"beat_gym9": false,
	"beat_gym10": false,
	"beat_gym11": false,
	"beat_gym12": false,
	"beat_gym13": false,
	"beat_champ_gate": false,
	"beat_arena_champ": false,
	"beat_trainer_house": false,
	"beat_obsidian": false, "intro_done": false,
	"first_battle_done": false, "used_heal_tile": false, "talked_nurse": false, "opened_dex_once": false}
	badges = []
	activity = {"checkin_day": 0, "checkin_last": "", "ray_day": 0, "ray_last": ""}
	_ensure_activity()
	dex_seen = {}
	dex_caught = {}
	visited_maps = {"dawn_town": true}
	map_id = "dawn_town"
	current_map = MAP_HOST
	return_position = Vector2(320, 256)
	spawn_cell = Vector2i(20, 16)
	clear_battle_return()
	clear_pre_battle_stand()
	party_changed.emit()
	bag_changed.emit()
	if is_dev_session or AccountDB.is_dev_account(current_account):
		is_dev_session = true
		apply_developer_kit()
	elif current_account != "":
		player_name = current_account

