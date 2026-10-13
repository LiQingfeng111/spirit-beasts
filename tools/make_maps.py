# -*- coding: utf-8 -*-
from pathlib import Path
import json
MAPS = Path(r"E:\桌面\Godot\spirit-beasts\data\maps")

def write_map(data):
    p = MAPS / f"{data['id']}.json"
    p.write_text(json.dumps(data, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    print("map", data["id"], data["name"])

def grid(w,h,ch="."):
    return [ch*w for _ in range(h)]

def setc(tiles,x,y,ch):
    r=list(tiles[y]); r[x]=ch; tiles[y]="".join(r)

def fill(tiles,x0,y0,x1,y1,ch):
    for y in range(y0,y1+1):
        for x in range(x0,x1+1):
            if 0<=y<len(tiles) and 0<=x<len(tiles[0]):
                setc(tiles,x,y,ch)

def border(tiles):
    h=len(tiles); w=len(tiles[0])
    for x in range(w):
        setc(tiles,x,0,"#"); setc(tiles,x,h-1,"#")
    for y in range(h):
        setc(tiles,0,y,"#"); setc(tiles,w-1,y,"#")

# mist_grove
w,h=36,28
tiles=grid(w,h); border(tiles)
fill(tiles,1,12,w-2,14,"="); fill(tiles,16,1,18,h-2,"=")
fill(tiles,4,4,12,10,"G"); fill(tiles,22,5,32,12,"G")
fill(tiles,6,16,14,24,"G"); fill(tiles,20,17,30,24,"G")
fill(tiles,8,11,10,12,"H"); setc(tiles,34,13,">"); setc(tiles,17,1,">")
write_map({
 "id":"mist_grove","name":"迷雾林间","bgm":"overworld",
 "floor":[0.28,0.5,0.32],"path":[0.7,0.62,0.4],"tile_size":16,
 "player_start":[32,13],"encounter_rate":0.18,"grass_tex":"obj_grass.png",
 "encounters":{"G":[
  {"species":"larvea","min_lv":4,"max_lv":8,"weight":25},
  {"species":"plumette","min_lv":4,"max_lv":8,"weight":20},
  {"species":"jacana","min_lv":5,"max_lv":9,"weight":20},
  {"species":"cleaf","min_lv":6,"max_lv":10,"weight":15},
  {"species":"draem","min_lv":7,"max_lv":11,"weight":10},
  {"species":"ivieron","min_lv":10,"max_lv":14,"weight":5},
 ]},
 "warps":[
  {"x":34,"y":13,"to":"dawn_town","tx":2,"ty":16,"label":"→晨曦镇"},
  {"x":17,"y":1,"to":"emerald_forest","tx":4,"ty":30,"label":"↑翠绿森林"},
 ],
 "npcs":[
  {"id":"fog","x":18,"y":13,"name":"采药人","sprite":"char_girl.png","kind":"talk","lines":["雾里沿着石板路走。","西边草丛多虫系草系。"]},
  {"id":"heal","x":9,"y":12,"name":"林间看护","sprite":"char_healer.png","kind":"healer"},
 ],
 "trainers":[
  {"id":"mist1","x":24,"y":10,"name":"雾行者","sprite":"npc.png","kind":"trainer",
   "lines_before":["雾中对战！"],"lines_after":["你看路更清楚。"],
   "party":[{"species":"larvea","level":8},{"species":"cleaf","level":10}],
   "flag":"beat_mist1","money":280}
 ],
 "decors":[
  {"tex":"obj_green_tree.png","x":5,"y":6,"s":0.42},
  {"tex":"obj_green_tree_bushy.png","x":11,"y":8,"s":0.4},
  {"tex":"obj_teal_tree.png","x":26,"y":7,"s":0.42},
  {"tex":"obj_teal_tree_bushy.png","x":30,"y":18,"s":0.4},
  {"tex":"obj_green_tree_small.png","x":8,"y":20,"s":0.38},
  {"tex":"obj_ruin_pillar.png","x":17,"y":8,"s":0.35},
  {"tex":"obj_grassrock1.png","x":14,"y":15,"s":0.5,"block":False},
 ]
})

# coral_cove
w,h=40,26
tiles=grid(w,h); border(tiles)
fill(tiles,1,1,w-2,8,"W"); fill(tiles,1,18,w-2,h-2,"W")
fill(tiles,2,10,w-3,16,"="); fill(tiles,18,1,21,10,"=")
fill(tiles,6,11,14,15,"G"); fill(tiles,22,11,34,15,"G")
fill(tiles,16,12,18,13,"H"); setc(tiles,19,1,">")
write_map({
 "id":"coral_cove","name":"珊瑚湾","bgm":"overworld",
 "floor":[0.55,0.72,0.45],"path":[0.85,0.75,0.55],"water":[0.2,0.45,0.8],
 "tile_size":16,"player_start":[19,3],"encounter_rate":0.16,"grass_tex":"obj_sand.png",
 "encounters":{"G":[
  {"species":"finsta","min_lv":5,"max_lv":9,"weight":30},
  {"species":"gulfin","min_lv":8,"max_lv":12,"weight":15},
  {"species":"friolera","min_lv":6,"max_lv":10,"weight":20},
  {"species":"jacana","min_lv":5,"max_lv":9,"weight":15},
  {"species":"pouch","min_lv":6,"max_lv":10,"weight":10},
 ]},
 "warps":[{"x":19,"y":1,"to":"warm_beach","tx":20,"ty":24,"label":"↑暖沙海滩"}],
 "npcs":[
  {"id":"fisher","x":12,"y":12,"name":"渔夫","sprite":"char_seller.png","kind":"talk","lines":["海湾水灵很多。","涨潮时草丛变成湿沙。"]},
  {"id":"sell","x":17,"y":13,"name":"湾商","sprite":"char_seller.png","kind":"seller"},
  {"id":"heal","x":18,"y":13,"name":"湾护","sprite":"char_healer.png","kind":"healer"},
 ],
 "trainers":[
  {"id":"cove1","x":28,"y":13,"name":"冲浪少年","sprite":"char_water_boss.png","kind":"trainer",
   "lines_before":["来比水花！"],"lines_after":["你的浪头更漂亮。"],
   "party":[{"species":"finsta","level":9},{"species":"gulfin","level":11}],
   "flag":"beat_cove1","money":360}
 ],
 "decors":[
  {"tex":"obj_palm.png","x":8,"y":10,"s":0.42},
  {"tex":"obj_palm_alt.png","x":14,"y":9,"s":0.4},
  {"tex":"obj_palm_small.png","x":30,"y":10,"s":0.38},
  {"tex":"obj_sandrock1.png","x":24,"y":14,"s":0.5,"block":False},
  {"tex":"obj_sandrock2.png","x":10,"y":15,"s":0.5,"block":False},
  {"tex":"obj_arena_water.png","x":32,"y":12,"s":0.22},
 ]
})

# crystal_falls
w,h=32,30
tiles=grid(w,h); border(tiles)
fill(tiles,14,1,17,h-2,"="); fill(tiles,1,14,w-2,16,"=")
fill(tiles,4,4,11,11,"W"); fill(tiles,20,4,28,11,"W")
fill(tiles,4,18,12,26,"G"); fill(tiles,19,18,28,26,"G")
fill(tiles,13,13,18,17,"H"); setc(tiles,15,h-2,">"); setc(tiles,15,1,">")
write_map({
 "id":"crystal_falls","name":"晶瀑谷","bgm":"overworld",
 "floor":[0.35,0.5,0.55],"path":[0.7,0.72,0.78],"water":[0.35,0.65,0.9],
 "tile_size":16,"player_start":[15,26],"encounter_rate":0.17,
 "encounters":{"G":[
  {"species":"friolera","min_lv":8,"max_lv":13,"weight":25},
  {"species":"draem","min_lv":8,"max_lv":13,"weight":20},
  {"species":"gulfin","min_lv":9,"max_lv":14,"weight":15},
  {"species":"cleaf","min_lv":8,"max_lv":12,"weight":15},
  {"species":"atrox","min_lv":10,"max_lv":14,"weight":10},
  {"species":"finiette","min_lv":14,"max_lv":18,"weight":3},
 ]},
 "warps":[
  {"x":15,"y":28,"to":"lake_haven","tx":18,"ty":4,"label":"↓湖畔镇"},
  {"x":15,"y":1,"to":"ash_trail","tx":12,"ty":22,"label":"↑灰烬小径"},
 ],
 "npcs":[
  {"id":"geo","x":16,"y":15,"name":"地质学者","sprite":"char_prof.png","kind":"talk","lines":["瀑布晶体反射月光。","北边灰烬小径更强。"]},
  {"id":"pc","x":14,"y":15,"name":"谷地终端","sprite":"char_young_girl.png","kind":"pc","lines":["晶瀑谷仓库节点。"]},
 ],
 "trainers":[
  {"id":"fall1","x":10,"y":20,"name":"瀑旁修行者","sprite":"char_grass_boss.png","kind":"trainer",
   "lines_before":["听瀑声，然后开战！"],"lines_after":["你的节奏很稳。"],
   "party":[{"species":"draem","level":12},{"species":"friolera","level":13},{"species":"ivieron","level":14}],
   "flag":"beat_fall1","money":480}
 ],
 "decors":[
  {"tex":"obj_ice_tree.png","x":6,"y":12,"s":0.4},
  {"tex":"obj_ice_tree.png","x":24,"y":12,"s":0.4},
  {"tex":"obj_ruin_gate.png","x":14,"y":8,"s":0.35},
  {"tex":"obj_icerock1.png","x":8,"y":22,"s":0.5,"block":False},
  {"tex":"obj_icerock2.png","x":25,"y":22,"s":0.5,"block":False},
  {"tex":"obj_teal_tree.png","x":20,"y":16,"s":0.38},
 ]
})

# ash_trail
w,h=28,26
tiles=grid(w,h); border(tiles)
fill(tiles,12,1,14,h-2,"="); fill(tiles,1,12,w-2,14,"=")
fill(tiles,3,3,10,10,"G"); fill(tiles,16,3,24,10,"G")
fill(tiles,3,16,10,22,"G"); fill(tiles,16,16,24,22,"G")
fill(tiles,11,11,15,15,"H"); setc(tiles,13,h-2,">"); setc(tiles,13,1,">")
write_map({
 "id":"ash_trail","name":"灰烬小径","bgm":"battle",
 "floor":[0.35,0.3,0.28],"path":[0.5,0.45,0.4],"tile_size":16,
 "player_start":[13,22],"encounter_rate":0.2,
 "encounters":{"G":[
  {"species":"atrox","min_lv":12,"max_lv":16,"weight":25},
  {"species":"cindrill","min_lv":12,"max_lv":16,"weight":20},
  {"species":"sparchu","min_lv":10,"max_lv":14,"weight":10},
  {"species":"charmadillo","min_lv":16,"max_lv":20,"weight":5},
  {"species":"draem","min_lv":12,"max_lv":16,"weight":15},
  {"species":"pluma","min_lv":15,"max_lv":19,"weight":5},
 ]},
 "warps":[
  {"x":13,"y":24,"to":"crystal_falls","tx":15,"ty":3,"label":"↓晶瀑谷"},
  {"x":13,"y":1,"to":"storm_ridge","tx":14,"ty":20,"label":"↑风暴岭"},
 ],
 "npcs":[
  {"id":"ash","x":13,"y":13,"name":"巡山员","sprite":"npc.png","kind":"talk","lines":["前方风暴岭强者汇聚。","这里火系岩石气息重。"]},
  {"id":"heal","x":12,"y":13,"name":"急救站","sprite":"char_healer.png","kind":"healer"},
 ],
 "trainers":[
  {"id":"ash1","x":8,"y":8,"name":"灰烬猎人","sprite":"char_grass_boss.png","kind":"trainer",
   "lines_before":["别被灰呛到！"],"lines_after":["火熄了。"],
   "party":[{"species":"atrox","level":15},{"species":"cindrill","level":16}],
   "flag":"beat_ash1","money":520},
  {"id":"ash2","x":20,"y":18,"name":"熔岩修行者","sprite":"gym_leader.png","kind":"trainer",
   "lines_before":["热浪之中见真章！"],"lines_after":["去风暴岭吧。"],
   "party":[{"species":"cindrill","level":16},{"species":"charmadillo","level":18},{"species":"pluma","level":17}],
   "flag":"beat_ash2","money":700}
 ],
 "decors":[
  {"tex":"obj_arean_fire.png","x":13,"y":8,"s":0.25},
  {"tex":"obj_ruin_pillar_broke.png","x":6,"y":14,"s":0.35},
  {"tex":"obj_ruin_pillar_broke_alt.png","x":20,"y":14,"s":0.35},
  {"tex":"obj_sandrock1.png","x":9,"y":20,"s":0.5,"block":False},
  {"tex":"obj_gate_pillar.png","x":12,"y":4,"s":0.5},
  {"tex":"obj_gate_top.png","x":13,"y":3,"s":0.5,"block":False},
 ]
})
print("new maps ok")
