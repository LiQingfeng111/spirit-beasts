from pathlib import Path
root = Path(r"E:\桌面\Godot\spirit-beasts")
for p in sorted(root.rglob("*")):
    if p.suffix.lower() not in {".gd", ".json", ".md", ".tscn", ".cfg", ".txt"}:
        continue
    if ".godot" in p.parts or "assets" in p.parts and p.suffix != ".md":
        if "assets" in p.parts and p.name not in {"CREDITS.md"}:
            continue
    b = p.read_bytes()
    if b.startswith(b"\xff\xfe") or b.startswith(b"\xfe\xff"):
        print("UTF16", p.relative_to(root))
        continue
    bom = b.startswith(b"\xef\xbb\xbf")
    try:
        t = b.decode("utf-8")
        cjk = sum(1 for c in t if "\u4e00" <= c <= "\u9fff")
        # detect mojibake markers
        bad = any(x in t for x in ["Ã", "Â", "æ", "å", "é", "ç", "è", "ä¸", "äº", "æ˜"])
        sample = ""
        for line in t.splitlines():
            if any("\u4e00" <= c <= "\u9fff" for c in line):
                sample = line.strip()[:60]
                break
        flag = "OK" if cjk and not bad else ("ASCII" if cjk==0 else "CHECK")
        if bom:
            flag += "+BOM"
        if cjk or bom or "CHECK" in flag:
            print(f"{flag:10} cjk={cjk:4} {p.relative_to(root)} :: {sample}")
    except UnicodeDecodeError:
        print("BADUTF8", p.relative_to(root))