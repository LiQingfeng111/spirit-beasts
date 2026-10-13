import json
from pathlib import Path
d=Path(r"E:\桌面\Godot\spirit-beasts\data\maps")
for p in sorted(d.glob("*.json")):
 if p.name=="index.json": continue
 data=json.loads(p.read_text(encoding="utf-8"))
 print(p.stem, data.get("name"), "tiles", len(data.get("tiles",[])), "x", len(data.get("tiles",[""])[0]) if data.get("tiles") else 0, "warps", [w.get("to") for w in data.get("warps",[])], "npc", len(data.get("npcs",[])), "tr", len(data.get("trainers",[])), "dec", len(data.get("decors",[])))