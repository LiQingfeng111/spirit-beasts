from pathlib import Path
import re
root = Path(r"E:\桌面\Godot\spirit-beasts")
# identifiers containing CJK
pat = re.compile(r"\b[A-Za-z_][\w\u4e00-\u9fff]*[\u4e00-\u9fff][\w\u4e00-\u9fff]*\b")
for p in root.rglob("*.gd"):
    t = p.read_text(encoding="utf-8")
    hits = sorted(set(pat.findall(t)))
    # also GameState.xxx with nonascii
    gs = re.findall(r"GameState\.([A-Za-z_\u4e00-\u9fff]+)", t)
    bad_gs = [g for g in gs if any("\u4e00" <= c <= "\u9fff" for c in g)]
    if hits or bad_gs:
        print(p.relative_to(root))
        for h in hits:
            print("  id", h)
        for g in sorted(set(bad_gs)):
            print("  GS", g)