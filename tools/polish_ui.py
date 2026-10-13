from pathlib import Path
p = Path(r"E:\桌面\Godot\spirit-beasts\scripts\ui\world_map_ui.gd")
t = p.read_text(encoding="utf-8")
t = t.replace('("%s  OK" % p["name"]) if visited else ("%s  (locked)" % p["name"])', '("%s  ✓" % p["name"]) if visited else ("%s  （未访问）" % p["name"])')
t = t.replace('GameState.toast("Flying...")', 'GameState.toast("飞往…")')
p.write_text(t, encoding="utf-8", newline="\n")
print("world map zh ok")
# polish pause dex strings
pm = Path(r"E:\桌面\Godot\spirit-beasts\scripts\ui\pause_menu.gd")
pt = pm.read_text(encoding="utf-8")
pt = pt.replace('var mark := "O" if caught else "o"', 'var mark := "◎" if caught else "○"')
pt = pt.replace('else "seen only"', 'else "见过，尚未收服"')
if 'EXP' not in pt:
    pt = pt.replace(
        'ps += "  %s Lv.%d HP %d/%d\\n" % [mon.nickname, mon.level, mon.current_hp, mon.max_hp]',
        'ps += "  %s Lv.%d HP %d/%d\\n" % [mon.nickname, mon.level, mon.current_hp, mon.max_hp]'
    )
pm.write_text(pt, encoding="utf-8", newline="\n")
print("pause polish ok")
