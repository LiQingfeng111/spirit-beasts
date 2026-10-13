# -*- coding: utf-8 -*-
from pathlib import Path
import json, shutil, os
ROOT = Path(r"E:/桌面/Godot/spirit-beasts")

def w(rel, text):
    p = ROOT / rel
    p.parent.mkdir(parents=True, exist_ok=True)
    p.write_text(text, encoding="utf-8", newline="\n")
    print("OK", rel)

def wjson(rel, obj):
    p = ROOT / rel
    p.parent.mkdir(parents=True, exist_ok=True)
    p.write_text(json.dumps(obj, ensure_ascii=False, indent=2), encoding="utf-8", newline="\n")
    print("OK json", rel)

# ---------- maps (original names, spirit beasts only) ----------
def rect_map(w, h, fill="."):
    rows = []
    for y in range(h):
        if y == 0 or y == h-1:
            rows.append("#" * w)
        else:
            rows.append("#" + fill*(w-2) + "#")
    return rows

def stamp(tiles, x, y, ch):
    row = list(tiles[y])
    if 0 <= x < len(row):
        row[x] = ch
        tiles[y] = "".join(row)

def stamp_rect(tiles, x0,y0,x1,y1, ch):
    for y in range(y0,y1+1):
        for x in range(x0,x1+1):
            stamp(tiles,x,y,ch)

# dawn town
t = rect_map(42, 30, ".")
stamp_rect(t, 4, 14, 37, 15, "=")  # path
stamp_rect(t, 12, 6, 13, 22, "=")
stamp_rect(t, 16, 10, 25, 16, "=")
stamp_rect(t, 35, 12, 39, 17, "G")  # east grass
stamp(t, 20, 3, ">")  # warp north mark visual
stamp(t, 20, 27, ">")
wjson("data/maps/dawn_town.json", {
  "id": "dawn_town", "name": "晨曦镇", "bgm": "overworld",
  "floor": [0.32, 0.68, 0.34], "path": [0.78, 0.68, 0.45],
  "tiles": t, "tile_size": 16, "player_start": [20, 16],
  "encounter_rate": 0.14,
  "encounters": {"G": [
    {"species":"larvea","min_lv":3,"max_lv":6,"weight":30},
    {"species":"pouch","min_lv":3,"max_lv":7,"weight":20},
    {"species":"jacana","min_lv":4,"max_lv":7,"weight":20},
    {"species":"friolera","min_lv":4,"max_lv":7,"weight":15},
    {"species":"atrox","min_lv":5,"max_lv":8,"weight":10},
    {"species":"draem","min_lv":5,"max_lv":8,"weight":5}
  ]},
  "warps": [
    {"x":20,"y":2,"to":"emerald_forest","tx":18,"ty":32,"label":"↑翠绿森林"},
    {"x":20,"y":28,"to":"warm_beach","tx":18,"ty":3,"label":"↓暖沙海滩"},
    {"x":39,"y":14,"to":"stone_route","tx":2,"ty":10,"label":"→岩途"}
  ],
  "npcs": [
    {"id":"prof","x":18,"y":12,"name":"博士·青木","sprite":"char_prof.png","kind":"starter_prof"},
    {"id":"healer","x":10,"y":11,"name":"看护员","sprite":"char_healer.png","kind":"healer"},
    {"id":"seller","x":22,"y":17,"name":"旅行商人","sprite":"char_seller.png","kind":"seller"},
    {"id":"pc","x":12,"y":11,"name":"灵兽中心终端","sprite":"char_young_girl.png","kind":"pc",
     "lines":["欢迎使用灵兽仓库。","可在菜单里管理队伍与仓库。"]},
    {"id":"hint","x":16,"y":18,"name":"路人","sprite":"char_girl.png","kind":"talk",
     "lines":["东边岩途通往湖畔镇。","菜单可打开仓库与世界地图。","N 键也可打开世界地图。"]}
  ],
  "trainers": [
    {"id":"gym1","x":32,"y":12,"name":"岩焰馆主·石磊","sprite":"gym_leader.png","kind":"gym",
     "lines_before":["我是火焰与岩石的守护者。","打败我，就送你徽章！"],
     "lines_after":["你已经证明了自己。继续填满图鉴吧。"],
     "party":[{"species":"atrox","level":9},{"species":"cindrill","level":11},{"species":"charmadillo","level":13}],
     "flag":"beat_gym","badge":"rockflame","money":1000}
  ],
  "decors": [
    {"tex":"obj_hospital.png","x":10,"y":9,"s":0.28},
    {"tex":"obj_house_large.png","x":32,"y":10,"s":0.3},
    {"tex":"obj_house_small.png","x":22,"y":8,"s":0.28},
    {"tex":"obj_arean_fire.png","x":32,"y":13,"s":0.22},
    {"tex":"obj_green_tree.png","x":5,"y":8,"s":0.4},
    {"tex":"obj_green_tree.png","x":7,"y":20,"s":0.4},
    {"tex":"obj_green_tree.png","x":28,"y":20,"s":0.4},
    {"tex":"obj_green_tree_bushy.png","x":38,"y":22,"s":0.38}
  ]
})

# forest
t = rect_map(36, 34, ".")
stamp_rect(t, 16, 2, 18, 31, "=")
stamp_rect(t, 12, 8, 15, 14, "G")
stamp_rect(t, 20, 16, 24, 24, "G")
wjson("data/maps/emerald_forest.json", {
  "id":"emerald_forest","name":"翠绿森林","bgm":"overworld",
  "floor":[0.18,0.45,0.22],"path":[0.45,0.55,0.3],
  "tiles":t,"tile_size":16,"player_start":[17,32],
  "encounter_rate":0.18,
  "encounters":{"G":[
    {"species":"larvea","min_lv":4,"max_lv":9,"weight":25},
    {"species":"cleaf","min_lv":5,"max_lv":10,"weight":20},
    {"species":"plumette","min_lv":4,"max_lv":9,"weight":15},
    {"species":"pouch","min_lv":5,"max_lv":10,"weight":15},
    {"species":"draem","min_lv":6,"max_lv":11,"weight":15},
    {"species":"ivieron","min_lv":8,"max_lv":12,"weight":8},
    {"species":"pluma","min_lv":12,"max_lv":16,"weight":2}
  ]},
  "warps":[{"x":17,"y":33,"to":"dawn_town","tx":20,"ty":4,"label":"↓晨曦镇"},
           {"x":17,"y":1,"to":"moon_cave","tx":8,"ty":12,"label":"↑月影洞窟"}],
  "npcs":[{"id":"r1","x":17,"y":8,"name":"研究员","sprite":"char_young_girl.png","kind":"talk",
           "lines":["羽雏→蔓羽兽→翠羽王。","洞窟里有岩石与暗影气息。"]}],
  "trainers":[{"id":"bug1","x":14,"y":12,"name":"虫系爱好者","sprite":"npc.png","kind":"trainer",
    "lines_before":["看看我的草系伙伴！"],"lines_after":["好厉害……"],
    "party":[{"species":"larvea","level":7},{"species":"cleaf","level":8}],"money":300}],
  "decors":[{"tex":"obj_green_tree.png","x":4,"y":y,"s":0.42} for y in range(4,28,3)]
    +[{"tex":"obj_teal_tree.png","x":30,"y":y,"s":0.42} for y in range(5,27,3)]
    +[{"tex":"obj_ruin_pillar.png","x":18,"y":16,"s":0.45},{"tex":"obj_arena_plant.png","x":18,"y":12,"s":0.28}]
})

# beach
t = rect_map(40, 28, ".")
stamp_rect(t, 1, 18, 38, 26, "W")
stamp_rect(t, 16, 2, 18, 16, "=")
stamp_rect(t, 10, 10, 14, 15, "G")
stamp_rect(t, 22, 10, 28, 15, "G")
wjson("data/maps/warm_beach.json", {
  "id":"warm_beach","name":"暖沙海滩","bgm":"overworld",
  "floor":[0.86,0.78,0.52],"path":[0.9,0.82,0.55],"water":[0.25,0.55,0.85],
  "tiles":t,"tile_size":16,"player_start":[17,3],
  "encounter_rate":0.16,
  "encounters":{"G":[
    {"species":"finsta","min_lv":4,"max_lv":9,"weight":25},
    {"species":"friolera","min_lv":5,"max_lv":10,"weight":25},
    {"species":"gulfin","min_lv":8,"max_lv":12,"weight":15},
    {"species":"jacana","min_lv":5,"max_lv":10,"weight":15},
    {"species":"atrox","min_lv":6,"max_lv":11,"weight":10},
    {"species":"finiette","min_lv":12,"max_lv":16,"weight":5},
    {"species":"sparchu","min_lv":5,"max_lv":9,"weight":5}
  ]},
  "warps":[{"x":17,"y":1,"to":"dawn_town","tx":20,"ty":26,"label":"↑晨曦镇"}],
  "npcs":[{"id":"surf","x":18,"y":12,"name":"冲浪客","sprite":"char_water_boss.png","kind":"talk",
           "lines":["霜灵和波鳍超可爱！","涡鳍能进化成海冠。"]}],
  "trainers":[{"id":"sw1","x":24,"y":12,"name":"泳者","sprite":"char_water_boss.png","kind":"trainer",
    "lines_before":["来比试水性！"],"lines_after":["你游得更快……"],
    "party":[{"species":"finsta","level":8},{"species":"friolera","level":9}],"money":350}],
  "decors":[{"tex":"obj_palm.png","x":x,"y":8,"s":0.42} for x in (5,10,28,34)]
    +[{"tex":"obj_arena_water.png","x":18,"y":14,"s":0.28},{"tex":"obj_house_small_alt.png","x":8,"y":6,"s":0.28}]
})

# stone route
t = rect_map(48, 20, ".")
stamp_rect(t, 1, 9, 46, 10, "=")
stamp_rect(t, 10, 6, 16, 8, "G")
stamp_rect(t, 28, 11, 36, 14, "G")
wjson("data/maps/stone_route.json", {
  "id":"stone_route","name":"岩途","bgm":"overworld",
  "floor":[0.55,0.5,0.4],"path":[0.7,0.62,0.45],
  "tiles":t,"tile_size":16,"player_start":[2,10],
  "encounter_rate":0.17,
  "encounters":{"G":[
    {"species":"atrox","min_lv":6,"max_lv":11,"weight":25},
    {"species":"jacana","min_lv":6,"max_lv":11,"weight":20},
    {"species":"pouch","min_lv":5,"max_lv":10,"weight":15},
    {"species":"cindrill","min_lv":10,"max_lv":14,"weight":10},
    {"species":"draem","min_lv":7,"max_lv":12,"weight":15},
    {"species":"larvea","min_lv":5,"max_lv":9,"weight":15}
  ]},
  "warps":[
    {"x":1,"y":10,"to":"dawn_town","tx":38,"ty":14,"label":"←晨曦镇"},
    {"x":46,"y":10,"to":"lake_haven","tx":3,"ty":12,"label":"→湖畔镇"},
    {"x":24,"y":2,"to":"moon_cave","tx":8,"ty":12,"label":"↑月影洞窟"}
  ],
  "npcs":[{"id":"hiker","x":20,"y":10,"name":"登山者","sprite":"npc.png","kind":"talk",
           "lines":["岩途风大，草里藏着火系灵兽。","北边洞窟很凉快。"]}],
  "trainers":[
    {"id":"t1","x":14,"y":8,"name":"短跑少年","sprite":"npc.png","kind":"trainer",
     "lines_before":["比比速度！"],"lines_after":["好快！"],
     "party":[{"species":"jacana","level":9},{"species":"atrox","level":10}],"money":400},
    {"id":"t2","x":34,"y":12,"name":"火系训练家","sprite":"char_grass_boss.png","kind":"trainer",
     "lines_before":["感受火焰！"],"lines_after":["熄灭了……"],
     "party":[{"species":"sparchu","level":10},{"species":"cindrill","level":12}],"money":500}
  ],
  "decors":[{"tex":"obj_grassrock1.png","x":x,"y":7,"s":0.5} for x in (8,18,30,40)]
    +[{"tex":"obj_ruin_pillar.png","x":24,"y":5,"s":0.4}]
})

# moon cave
t = rect_map(20, 16, ".")
stamp_rect(t, 3, 3, 7, 7, "#")
stamp_rect(t, 12, 3, 16, 7, "#")
stamp_rect(t, 6, 9, 13, 11, "G")
wjson("data/maps/moon_cave.json", {
  "id":"moon_cave","name":"月影洞窟","bgm":"battle",
  "floor":[0.25,0.25,0.3],"path":[0.35,0.35,0.4],
  "tiles":t,"tile_size":16,"player_start":[10,13],
  "encounter_rate":0.22,
  "encounters":{"G":[
    {"species":"draem","min_lv":8,"max_lv":13,"weight":25},
    {"species":"friolera","min_lv":8,"max_lv":13,"weight":20},
    {"species":"atrox","min_lv":9,"max_lv":14,"weight":20},
    {"species":"pouch","min_lv":7,"max_lv":12,"weight":15},
    {"species":"gulfin","min_lv":10,"max_lv":14,"weight":10},
    {"species":"ivieron","min_lv":10,"max_lv":14,"weight":10}
  ]},
  "warps":[
    {"x":10,"y":14,"to":"stone_route","tx":24,"ty":4,"label":"↓岩途"},
    {"x":10,"y":1,"to":"emerald_forest","tx":17,"ty":3,"label":"↑森林出口"}
  ],
  "npcs":[{"id":"miner","x":10,"y":8,"name":"矿工","sprite":"npc.png","kind":"talk",
           "lines":["洞窟里回声很重。","听说深处有强大灵兽的影子。"]}],
  "trainers":[{"id":"c1","x":5,"y":10,"name":"洞窟探险者","sprite":"npc.png","kind":"trainer",
    "lines_before":["黑暗中战斗吧！"],"lines_after":["亮堂了……"],
    "party":[{"species":"draem","level":11},{"species":"friolera","level":12}],"money":450}],
  "decors":[{"tex":"obj_ruin_pillar.png","x":4,"y":4,"s":0.4},{"tex":"obj_ruin_pillar.png","x":15,"y":4,"s":0.4}]
})

# lake haven - second town
t = rect_map(36, 26, ".")
stamp_rect(t, 3, 12, 32, 13, "=")
stamp_rect(t, 16, 4, 17, 20, "=")
stamp_rect(t, 22, 8, 28, 11, "H")  # heal tiles area as path with H
stamp_rect(t, 8, 16, 14, 20, "G")
wjson("data/maps/lake_haven.json", {
  "id":"lake_haven","name":"湖畔镇","bgm":"overworld",
  "floor":[0.3,0.55,0.4],"path":[0.75,0.7,0.5],
  "tiles":t,"tile_size":16,"player_start":[3,12],
  "encounter_rate":0.12,
  "encounters":{"G":[
    {"species":"finsta","min_lv":8,"max_lv":13,"weight":20},
    {"species":"cleaf","min_lv":8,"max_lv":13,"weight":20},
    {"species":"gulfin","min_lv":10,"max_lv":15,"weight":15},
    {"species":"ivieron","min_lv":10,"max_lv":15,"weight":15},
    {"species":"cindrill","min_lv":10,"max_lv":15,"weight":15},
    {"species":"pluma","min_lv":14,"max_lv":18,"weight":5},
    {"species":"finiette","min_lv":14,"max_lv":18,"weight":5},
    {"species":"charmadillo","min_lv":14,"max_lv":18,"weight":5}
  ]},
  "warps":[
    {"x":1,"y":12,"to":"stone_route","tx":45,"ty":10,"label":"←岩途"},
    {"x":17,"y":2,"to":"storm_ridge","tx":12,"ty":20,"label":"↑风暴岭"}
  ],
  "npcs":[
    {"id":"nurse","x":24,"y":9,"name":"湖畔看护","sprite":"char_healer.png","kind":"healer"},
    {"id":"pc2","x":26,"y":9,"name":"仓库终端","sprite":"char_young_girl.png","kind":"pc",
     "lines":["湖畔镇仓库已连接。"]},
    {"id":"shop2","x":20,"y":13,"name":"道具商","sprite":"char_seller.png","kind":"seller"},
    {"id":"guide","x":12,"y":12,"name":"向导","sprite":"char_girl.png","kind":"talk",
     "lines":["北边风暴岭有第二馆主。","站在 H 地砖也能回复。"]}
  ],
  "trainers":[
    {"id":"gym2","x":17,"y":6,"name":"湖馆主·清涟","sprite":"char_water_boss.png","kind":"gym",
     "lines_before":["湖水映出你的决心。","来吧！"],
     "lines_after":["徽章归你。愿你走得更远。"],
     "party":[{"species":"gulfin","level":14},{"species":"friolera","level":15},{"species":"finiette","level":17}],
     "flag":"beat_gym2","badge":"lake","money":1800}
  ],
  "decors":[
    {"tex":"obj_hospital.png","x":24,"y":7,"s":0.26},
    {"tex":"obj_house_large_alt.png","x":14,"y":5,"s":0.28},
    {"tex":"obj_teal_tree.png","x":5,"y":6,"s":0.4},
    {"tex":"obj_teal_tree.png","x":30,"y":16,"s":0.4},
    {"tex":"obj_arena_water.png","x":18,"y":10,"s":0.25}
  ]
})

# storm ridge
t = rect_map(28, 24, ".")
stamp_rect(t, 12, 2, 14, 21, "=")
stamp_rect(t, 6, 8, 11, 14, "G")
stamp_rect(t, 15, 8, 21, 14, "G")
wjson("data/maps/storm_ridge.json", {
  "id":"storm_ridge","name":"风暴岭","bgm":"battle",
  "floor":[0.4,0.42,0.48],"path":[0.55,0.55,0.6],
  "tiles":t,"tile_size":16,"player_start":[13,21],
  "encounter_rate":0.2,
  "encounters":{"G":[
    {"species":"jacana","min_lv":12,"max_lv":17,"weight":20},
    {"species":"cindrill","min_lv":12,"max_lv":17,"weight":20},
    {"species":"gulfin","min_lv":12,"max_lv":17,"weight":15},
    {"species":"ivieron","min_lv":12,"max_lv":17,"weight":15},
    {"species":"charmadillo","min_lv":16,"max_lv":20,"weight":10},
    {"species":"pluma","min_lv":16,"max_lv":20,"weight":10},
    {"species":"finiette","min_lv":16,"max_lv":20,"weight":10}
  ]},
  "warps":[{"x":13,"y":22,"to":"lake_haven","tx":17,"ty":4,"label":"↓湖畔镇"}],
  "npcs":[{"id":"wind","x":13,"y":5,"name":"风语者","sprite":"char_prof.png","kind":"talk",
           "lines":["这里是强者试炼地。","收集两枚徽章后，传说会睁开眼。"]}],
  "trainers":[
    {"id":"elite1","x":10,"y":10,"name":"岭上剑士","sprite":"gym_leader.png","kind":"trainer",
     "lines_before":["只有强者能登顶！"],"lines_after":["去吧。"],
     "party":[{"species":"cindrill","level":16},{"species":"ivieron","level":16},{"species":"gulfin","level":16}],"money":800},
    {"id":"elite2","x":16,"y":10,"name":"风暴使","sprite":"char_grass_boss.png","kind":"trainer",
     "lines_before":["风暴不会停！"],"lines_after":["你就是风暴。"],
     "party":[{"species":"jacana","level":17},{"species":"charmadillo","level":18}],"money":900}
  ],
  "decors":[{"tex":"obj_ruin_pillar.png","x":8,"y":4,"s":0.45},{"tex":"obj_ruin_pillar.png","x":18,"y":4,"s":0.45},
            {"tex":"obj_gate_pillar.png","x":12,"y":3,"s":0.5},{"tex":"obj_gate_top.png","x":13,"y":2,"s":0.5}]
})

# index
wjson("data/maps/index.json", {
  "start":"dawn_town",
  "maps":["dawn_town","emerald_forest","warm_beach","stone_route","moon_cave","lake_haven","storm_ridge"]
})

print("maps written")