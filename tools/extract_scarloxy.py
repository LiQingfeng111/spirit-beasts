# -*- coding: utf-8 -*-
from PIL import Image, ImageDraw
import os, shutil

SRC = r"E:\桌面\Godot\spirit-beasts\assets\_download\Python-Monsters\graphics"
OUT = r"E:\桌面\Godot\spirit-beasts\assets\graphics"
TP = r"E:\桌面\Godot\spirit-beasts\assets\third_party\scarloxy"
os.makedirs(OUT, exist_ok=True)

for sub in ["monsters","characters","backgrounds","objects","ui","icons","attacks","tilesets"]:
    s = os.path.join(SRC, sub)
    d = os.path.join(TP, sub)
    if os.path.isdir(d):
        shutil.rmtree(d)
    if os.path.isdir(s):
        shutil.copytree(s, d)

mons = [
    "Atrox","Charmadillo","Cindrill","Cleaf","Draem","Finiette","Finsta","Friolera",
    "Gulfin","Ivieron","Jacana","Larvea","Pluma","Plumette","Pouch","Sparchu"
]
for name in mons:
    path = os.path.join(SRC, "monsters", f"{name}.png")
    im = Image.open(path).convert("RGBA")
    w, h = im.size
    fw, fh = w // 4, h // 2
    front = im.crop((0, 0, fw, fh))
    back = front.transpose(Image.FLIP_LEFT_RIGHT)
    attack = im.crop((0, fh, fw, fh * 2))
    sid = name.lower()
    front.save(os.path.join(OUT, f"mon_{sid}.png"))
    back.save(os.path.join(OUT, f"mon_{sid}_back.png"))
    attack.save(os.path.join(OUT, f"mon_{sid}_attack.png"))
    ip = os.path.join(SRC, "icons", f"{name}.png")
    if os.path.exists(ip):
        shutil.copy2(ip, os.path.join(OUT, f"icon_{sid}.png"))
    print("mon", sid, front.size)

chars = {
    "player": "player.png",
    "npc": "young_guy.png",
    "prof": "blond.png",
    "healer": "hat_girl.png",
    "seller": "straw.png",
    "gym_leader": "fire_boss.png",
    "grass_boss": "grass_boss.png",
    "water_boss": "water_boss.png",
    "girl": "purple_girl.png",
    "young_girl": "young_girl.png",
}
for out_name, src_name in chars.items():
    im = Image.open(os.path.join(SRC, "characters", src_name)).convert("RGBA")
    w, h = im.size
    fw, fh = w // 4, h // 4
    im.save(os.path.join(OUT, f"char_{out_name}_sheet.png"))
    frame = im.crop((0, 0, fw, fh))
    if out_name in ("player", "npc", "gym_leader"):
        frame.save(os.path.join(OUT, f"{out_name}.png"))
    else:
        frame.save(os.path.join(OUT, f"char_{out_name}.png"))
    print("char", out_name, frame.size)

for i, name in enumerate(["forest", "sand", "ice"]):
    im = Image.open(os.path.join(SRC, "backgrounds", f"{name}.png")).convert("RGBA")
    im.save(os.path.join(OUT, f"battle_bg_{i}.png"))
    im.save(os.path.join(OUT, f"battle_bg_{name}.png"))
    print("bg", name, im.size)

for fn in [
    "green_tree.png","green_tree_bushy.png","green_tree_small.png","house_large.png","house_small.png",
    "hospital.png","grass.png","palm.png","gate_pillar.png","gate_top.png","ruin_pillar.png",
    "teal_tree.png","house_large_alt.png","house_small_alt.png","arean_fire.png","arena_plant.png","arena_water.png",
    "grassrock1.png","grassrock2.png","sand.png"
]:
    sp = os.path.join(SRC, "objects", fn)
    if os.path.exists(sp):
        shutil.copy2(sp, os.path.join(OUT, f"obj_{fn}"))

shutil.copy2(os.path.join(SRC, "ui", "notice.png"), os.path.join(OUT, "ui_notice.png"))
shutil.copy2(os.path.join(SRC, "ui", "star.png"), os.path.join(OUT, "ui_star.png"))
shutil.copy2(os.path.join(SRC, "ui", "health.png"), os.path.join(OUT, "ui_health.png"))
shutil.copy2(os.path.join(SRC, "tilesets", "world.png"), os.path.join(OUT, "tileset_world.png"))
shutil.copy2(os.path.join(SRC, "tilesets", "indoor.png"), os.path.join(OUT, "tileset_indoor.png"))
shutil.copy2(os.path.join(SRC, "tilesets", "coast.png"), os.path.join(OUT, "tileset_coast.png"))

ball = Image.new("RGBA", (32, 32), (0, 0, 0, 0))
d = ImageDraw.Draw(ball)
d.ellipse((2, 2, 30, 30), fill=(220, 60, 60, 255), outline=(40, 40, 40, 255))
d.ellipse((2, 2, 30, 16), fill=(240, 240, 240, 255), outline=(40, 40, 40, 255))
d.rectangle((2, 14, 30, 18), fill=(40, 40, 40, 255))
d.ellipse((12, 12, 20, 20), fill=(240, 240, 240, 255), outline=(40, 40, 40, 255))
ball.save(os.path.join(OUT, "spirit_ball.png"))

panel = Image.new("RGBA", (64, 64), (30, 40, 70, 230))
d = ImageDraw.Draw(panel)
d.rectangle((1, 1, 62, 62), outline=(220, 220, 255, 255))
panel.save(os.path.join(OUT, "ui_panel.png"))

print("DONE", len(os.listdir(OUT)))
