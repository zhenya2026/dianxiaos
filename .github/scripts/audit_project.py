#!/usr/bin/env python3
"""Generate a compact, reproducible audit report for the extracted Godot project."""
from pathlib import Path
import re, json, struct

ROOT = Path(".")
OUT = ROOT / "build" / "audit"
OUT.mkdir(parents=True, exist_ok=True)

def files(pattern):
    return sorted(p for p in ROOT.rglob(pattern) if ".godot" not in p.parts and "build" not in p.parts)

def png_size(path):
    try:
        with path.open("rb") as f:
            head=f.read(24)
        if head[:8] == b"\x89PNG\r\n\x1a\n":
            return f"{struct.unpack('>I',head[16:20])[0]}x{struct.unpack('>I',head[20:24])[0]}"
    except OSError:
        pass
    return "unknown"

lines=["# Godot Project Audit","",f"- Project root: {ROOT.resolve()}",""]
project=ROOT/"project.godot"
if project.exists():
    data=project.read_text(encoding="utf-8",errors="replace")
    lines += ["## Project settings","", "```ini", data, "```",""]
    main=re.search(r'(?m)^run/main_scene="([^"]+)"',data)
    lines += [f"- Main scene: {main.group(1) if main else 'NOT FOUND'}"]
    lines += ["- Configured input actions:"]
    lines += [f"  - {m.group(1)}" for m in re.finditer(r'(?m)^([A-Za-z0-9_]+)=\{',data)]
else:
    lines += ["ERROR: project.godot missing"]

lines += ["","## Scenes",""]
for p in files("*.tscn"):
    raw=p.read_text(encoding="utf-8",errors="replace")
    ext=re.findall(r'(?m)^\[ext_resource[^\]]*path="([^"]+)"',raw)
    nodes=re.findall(r'(?m)^\[node name="([^"]+)" type="([^"]+)"',raw)
    lines += [f"### {p}",f"- Nodes: {len(nodes)}; external resources: {len(ext)}"]
    lines += [f"- Node types: {', '.join(sorted(set(t for _,t in nodes)))}"]
    lines += [f"- External: {', '.join(ext[:30])}"]

lines += ["","## GDScript inventory",""]
for p in files("*.gd"):
    raw=p.read_text(encoding="utf-8",errors="replace")
    funcs=re.findall(r'(?m)^func\s+([A-Za-z0-9_]+)\s*\(',raw)
    classes=re.findall(r'(?m)^class_name\s+(\w+)',raw)
    extends=re.findall(r'(?m)^extends\s+(.+)$',raw)
    lines += [f"### {p}",f"- Lines: {len(raw.splitlines())}; functions: {len(funcs)}"]
    lines += [f"- Extends: {', '.join(extends) if extends else 'unspecified'}"]
    if classes: lines += [f"- class_name: {', '.join(classes)}"]
    lines += ["- Functions: " + (", ".join(funcs) if funcs else "none")]

lines += ["","## Image assets",""]
for p in files("*"):
    if p.is_file() and p.suffix.lower() in {".png",".jpg",".jpeg",".webp"}:
        lines += [f"- {p} — {png_size(p)} — {p.stat().st_size} bytes"]

lines += ["","## Static implementation signals",""]
all_gd="\n".join(p.read_text(encoding="utf-8",errors="replace") for p in files("*.gd"))
checks={
 "CharacterBody2D":r"CharacterBody2D",
 "move_and_slide":r"move_and_slide",
 "StaticBody2D":r"StaticBody2D",
 "CollisionShape2D":r"CollisionShape2D",
 "Area2D":r"Area2D",
 "FileAccess / save-load":r"FileAccess|store_var|JSON\.stringify",
 "NPC schedule/time":r"schedule|日程|time_of_day|game_time",
 "Quest/task":r"quest|任务",
 "Autoload/global state":r"autoload|GameState",
}
for name,pat in checks.items():
    lines += [f"- {name}: {'present' if re.search(pat,all_gd,re.I) else 'not detected'}"]
report="\n".join(lines)+"\n"
(OUT/"project-audit.md").write_text(report,encoding="utf-8")
print(report)
