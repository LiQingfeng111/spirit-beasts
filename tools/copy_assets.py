from pathlib import Path
import shutil
ROOT = Path(r"E:\桌面\Godot\spirit-beasts")
PM = Path(r"E:\桌面\工具\游戏\参考\Python-Monsters")
if not (PM / "graphics").exists():
    PM = ROOT / "assets" / "_download" / "Python-Monsters"
GFX = ROOT / "assets" / "graphics"
SPECIES = ["Sparchu","Cindrill","Charmadillo","Finsta","Gulfin","Finiette","Plumette","Ivieron","Pluma","Larvea","Cleaf","Jacana","Pouch","Atrox","Draem","Friolera"]
try:
    from PIL import Image
    has_pil = True
except Exception:
    has_pil = False
    print("no pil")
mon_dir = PM / "graphics" / "monsters"
icon_dir = PM / "graphics" / "icons"
obj_dir = PM / "graphics" / "objects"
bg_dir = PM / "graphics" / "backgrounds"
ui_dir = PM / "graphics" / "ui"
tile_dir = PM / "graphics" / "tilesets"
atk_dir = PM / "graphics" / "attacks"
water_dir = tile_dir / "water"
for name in SPECIES:
    src = mon_dir / f"{name}.png"
    if not src.exists():
        print("miss", name); continue
    shutil.copy2(src, GFX / f"mon_{name.lower()}.png")
    ic = icon_dir / f"{name}.png"
    if ic.exists():
        shutil.copy2(ic, GFX / f"icon_{name.lower()}.png")
    if has_pil:
        im = Image.open(src).convert("RGBA")
        im.transpose(Image.FLIP_LEFT_RIGHT).save(GFX / f"mon_{name.lower()}_back.png")
        atk = im.copy(); px = atk.load(); w,h = atk.size
        for y in range(h):
            for x in range(w):
                r,g,b,a = px[x,y]
                if a == 0: continue
                px[x,y] = (min(255,int(r*1.08+8)), min(255,int(g*1.05)), min(255,b), a)
        atk.save(GFX / f"mon_{name.lower()}_attack.png")
    print("up", name, src.stat().st_size, "->", (GFX/f"mon_{name.lower()}.png").stat().st_size)
for src in obj_dir.glob("*.png"):
    shutil.copy2(src, GFX / f"obj_{src.name.lower()}")
for k,v in [("forest.png","battle_bg_forest.png"),("sand.png","battle_bg_sand.png"),("ice.png","battle_bg_ice.png")]:
    if (bg_dir/k).exists():
        shutil.copy2(bg_dir/k, GFX/v)
if (bg_dir/"forest.png").exists(): shutil.copy2(bg_dir/"forest.png", GFX/"battle_bg_0.png")
if (bg_dir/"sand.png").exists(): shutil.copy2(bg_dir/"sand.png", GFX/"battle_bg_1.png")
if (bg_dir/"ice.png").exists(): shutil.copy2(bg_dir/"ice.png", GFX/"battle_bg_2.png")
for src in ui_dir.glob("*.png"):
    shutil.copy2(src, GFX / f"ui_{src.name.lower()}")
for nm,dst in [("world.png","tileset_world.png"),("coast.png","tileset_coast.png"),("indoor.png","tileset_indoor.png")]:
    if (tile_dir/nm).exists(): shutil.copy2(tile_dir/nm, GFX/dst)
if water_dir.exists():
    for src in water_dir.glob("*.png"):
        shutil.copy2(src, GFX / f"water_{src.stem}.png")
if atk_dir.exists():
    for src in atk_dir.glob("*.png"):
        shutil.copy2(src, GFX / f"atk_{src.name.lower()}")
ign = ROOT/"assets"/"_download"/".gdignore"
ign.parent.mkdir(parents=True, exist_ok=True)
ign.write_text("# ignore download tree\n", encoding="ascii")
print("done assets", PM)
