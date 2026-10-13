from pathlib import Path
p = Path(r"E:\桌面\Godot\spirit-beasts")
(p / "assets" / "_download").mkdir(parents=True, exist_ok=True)
(p / "assets" / "_download" / ".gdignore").write_text("# Ignore downloaded reference packs so Godot does not import them.\n", encoding="ascii")
imp = p / "assets" / "audio" / "explosion.wav.import"
imp.unlink(missing_ok=True)
removed = []
imp_dir = p / ".godot" / "imported"
if imp_dir.exists():
    for f in imp_dir.glob("explosion.wav*"):
        f.unlink(missing_ok=True)
        removed.append(f.name)
for f in (p / "assets" / "_download").rglob("explosion.wav.import"):
    f.unlink(missing_ok=True)
    removed.append(str(f))
print("gdignore", (p / "assets" / "_download" / ".gdignore").exists())
print("import_gone", not imp.exists())
print("removed", removed)