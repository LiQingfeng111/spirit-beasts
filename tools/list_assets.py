from pathlib import Path
roots = [
 Path(r"E:\桌面\工具\游戏\参考\Python-Monsters\graphics"),
 Path(r"E:\桌面\Godot\spirit-beasts\assets\_download\Python-Monsters\graphics") if Path(r"E:\桌面\Godot\spirit-beasts\assets\_download\Python-Monsters\graphics").exists() else None,
 Path(r"E:\桌面\Godot\spirit-beasts\assets\graphics"),
]
for r in roots:
  if not r or not r.exists():
    print("MISSING", r); continue
  print("====", r)
  for p in sorted(r.rglob("*")):
    if p.is_file() and p.suffix.lower() in {".png",".jpg",".svg"}:
      print(p.relative_to(r), p.stat().st_size)