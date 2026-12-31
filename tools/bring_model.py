#!/usr/bin/env python3
"""Brings approved Grab3D models (branch v0.8-model-textures, docs/free_models) into assets/realism/models.

    python3 tools/bring_model.py mudbrick-house warehouse ...
Only models the owner has approved are on that branch: 290 on 31 December 2026. Adds a line to PHONE_COPIES.csv.
"""
import os, subprocess, sys
HERE = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); BRANCH = "origin/v0.8-model-textures"; BASE = "docs/free_models/models"
OUT = os.path.join(HERE, "assets", "realism", "models"); LIST = os.path.join(HERE, "docs", "realism", "PHONE_COPIES.csv")
repo = os.environ.get("REPO", HERE)
tree = subprocess.check_output(["git", "-C", repo, "ls-tree", "-r", "--name-only", BRANCH, BASE], text=True).split()
index = subprocess.check_output(["git", "-C", repo, "show", BRANCH + ":docs/free_models/INDEX.md"], text=True)
rows = open(LIST, encoding="utf-8").read()
for name in sys.argv[1:]:
    page = next((c.strip() for l in index.splitlines() if "| %s |" % name in l for c in l.split("|") if "https://" in c), "https://grab3d.com")
    for end in [".glb", "_far.glb", "_shade.png"]:
        path = next((t for t in tree if t.endswith("/" + name + end)), None)
        if path is None: print("missing", name + end); continue
        file = (name + end).replace("-", "_"); open(os.path.join(OUT, file), "wb").write(subprocess.check_output(["git", "-C", repo, "show", BRANCH + ":" + path]))
        line = "models/%s,%s,0,docs/free_models on v0.8-model-textures,Grab3D,%s,CC0" % (file, "model", page)
        if "models/%s," % file not in rows: rows = rows.rstrip("\n") + "\n" + line + "\n"
    print(name)
open(LIST, "w", encoding="utf-8").write(rows)
