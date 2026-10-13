import json
from pathlib import Path
MAPS = Path(r"E:\桌面\Godot\spirit-beasts\data\maps")
ids=set()
for p in MAPS.glob("*.json"):
    if p.name=="index.json": continue
    d=json.loads(p.read_text(encoding="utf-8"))
    ids.add(d["id"])
    print(d["id"], d.get("name"), "warps", [w.get("to") for w in d.get("warps",[])], "enc", len(d.get("encounters",{}).get("G",[])), "dec", len(d.get("decors",[])))
print("--- missing warp targets ---")
for p in MAPS.glob("*.json"):
    if p.name=="index.json": continue
    d=json.loads(p.read_text(encoding="utf-8"))
    for w in d.get("warps",[]):
        if w.get("to") not in ids:
            print("BAD", d["id"], "->", w.get("to"))
idx=json.loads((MAPS/"index.json").read_text(encoding="utf-8"))
print("index maps", idx["maps"])
missing=[m for m in idx["maps"] if m not in ids]
extra=[m for m in ids if m not in idx["maps"]]
print("missing files", missing, "extra", extra)
# check key scripts parse-ish
for rel in ["scripts/ui/pause_menu.gd","scripts/world/json_map_builder.gd","scripts/ui/world_map_ui.gd","scripts/world/npc.gd"]:
    t=(Path(r"E:\桌面\Godot\spirit-beasts")/rel).read_text(encoding="utf-8")
    assert "extends" in t or "class_name" in t
    print(rel, "ok", "lines", t.count("\n")+1)
