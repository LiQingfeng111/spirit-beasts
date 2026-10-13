## 晨曦镇：疗愈所 / 馆 / 东草丛 / 通往森林与海滩
extends Node2D

const T := 16.0
const COLS := 48.0
const ROWS := 34.0

func _ready() -> void:
	MapCommon.add_rect(self, Vector2.ZERO, Vector2(COLS * T, ROWS * T), Color(0.32, 0.68, 0.34), -10)
	MapCommon.add_border(self, COLS, ROWS)
	# 小路
	MapCommon.add_rect(self, MapCommon.cell(4, 16), Vector2(40 * T, 2.5 * T), Color(0.78, 0.68, 0.45), -8)
	MapCommon.add_rect(self, MapCommon.cell(14, 6), Vector2(2.5 * T, 22 * T), Color(0.78, 0.68, 0.45), -8)
	MapCommon.add_rect(self, MapCommon.cell(18, 11), Vector2(12 * T, 9 * T), Color(0.8, 0.72, 0.5), -8)
	# 建筑贴图
	MapCommon.add_sprite_obj(self, "res://assets/graphics/obj_hospital.png", MapCommon.cell(10, 10), 0.28, true)
	MapCommon.add_sprite_obj(self, "res://assets/graphics/obj_house_large.png", MapCommon.cell(34, 11), 0.32, true)
	MapCommon.add_sprite_obj(self, "res://assets/graphics/obj_house_small.png", MapCommon.cell(22, 9), 0.3, true)
	MapCommon.add_sprite_obj(self, "res://assets/graphics/obj_arean_fire.png", MapCommon.cell(34, 14), 0.25, false)
	# 装饰树
	for p in [Vector2(5, 8), Vector2(7, 20), Vector2(25, 7), Vector2(40, 20), Vector2(42, 8), Vector2(6, 26), Vector2(28, 24)]:
		MapCommon.add_sprite_obj(self, "res://assets/graphics/obj_green_tree.png", MapCommon.cell(p.x, p.y), 0.4, true)
	for p in [Vector2(12, 22), Vector2(30, 20), Vector2(38, 26)]:
		MapCommon.add_sprite_obj(self, "res://assets/graphics/obj_green_tree_bushy.png", MapCommon.cell(p.x, p.y), 0.38, true)
	# 东边草丛
	MapCommon.make_grass_patch(self, 40, 14, 46, 20,
		PackedStringArray(["caterpie", "oddish", "pidgey", "rattata", "growlithe", "gastly"]), 3, 8, 0.15)
	# NPC
	MapCommon.make_npc(self, "res://assets/graphics/char_prof.png", Vector2(20, 13), {
		"npc_name": "博士·青木", "is_starter_prof": true
	})
	MapCommon.make_npc(self, "res://assets/graphics/char_healer.png", Vector2(10, 12), {
		"npc_name": "看护员", "is_healer": true
	})
	MapCommon.make_npc(self, "res://assets/graphics/char_seller.png", Vector2(23, 17), {
		"npc_name": "旅行商人", "is_seller": true
	})
	MapCommon.make_npc(self, "res://assets/graphics/gym_leader.png", Vector2(34, 13), {
		"npc_name": "馆主·石磊", "is_gym_leader": true
	})
	MapCommon.make_npc(self, "res://assets/graphics/char_girl.png", Vector2(17, 18), {
		"npc_name": "路人",
		"lines": PackedStringArray([
			"北边是翠绿森林，南边是暖沙海滩。",
			"C 打开菜单可以看完整图鉴！",
			"Z/空格对话，WASD 移动。"
		])
	})
	# 传送
	MapCommon.make_warp(self, Vector2(15, 3), "res://scenes/world/forest.tscn", Vector2(240, 480), "↑ 翠绿森林", Color(0.2, 0.7, 0.3, 0.75))
	MapCommon.make_warp(self, Vector2(15, 31), "res://scenes/world/beach.tscn", Vector2(240, 48), "↓ 暖沙海滩", Color(0.85, 0.75, 0.3, 0.75))
	# 地图名只在 HUD 显示，世界内不挂标题/提示（防重影）
