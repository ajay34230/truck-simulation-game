# Zero-cost, sequential development workflow
Start with PROJECT_STATUS.md, PHASE_QUEUE.md, AGENTS.md and docs/knowledge_graph.json. The phase-tracking agent owns the queue, issues one tiny task, records measured evidence and releases the next gate. Resume there when a session ends; no implied background work.

## Reviewed free skills and tools (v0.6)
- [Godot Agent Skills: physics](https://github.com/EL4CTEO/godot-skills/blob/main/skills/godot-physics/SKILL.md) and [performance](https://github.com/EL4CTEO/godot-skills/blob/main/skills/godot-performance/SKILL.md): MIT, Godot 4.8+, reviewed read-only. Apply fixed-timestep physics, explicit collision layers, typed hot-path data, measure-before-optimization, no physics bodies for simple mathematical state and existing Compatibility renderer on mobile. No installer or upstream scripts executed.
- [Godot native headless testing](https://docs.godotengine.org/en/stable/tutorials/editor/command_line_tutorial.html), [Performance](https://docs.godotengine.org/en/stable/classes/class_performance.html), [GUT](https://github.com/bitwes/Gut) (MIT): native tests already cover this project; GUT is optional dev-only if needed.
- [Graphify](https://github.com/Graphify-Labs/graphify), upstream license and support details in RESEARCH_NOTES.md. Existing incremental local graph is more appropriate for GDScript here; no external dependency or hosted costs.
- [ripgrep](https://github.com/BurntSushi/ripgrep) (MIT/Unlicense): targeted symbol lookup; git diff and graph reduce context. No external service, no arbitrary installer. Context Mode is not strict open source under its current license, so use bounded outputs and local graph instead.

## Per-task token budget
1. Read queue row and relevant graph symbols, not full project.
2. Read only the named module/test and current git diff.
3. Implement smallest change; test with `godot --headless --path . --script res://tests/<specific>.gd`.
4. Record numerical result and known limits. Supervisor approves or returns task; no fake done.
5. Run `python3 tools/update_graph.py` once if scripts changed. Commit coherent checkpoint(s).
6. `bash tools/test.sh` only at integration/release gates, then one signed APK at milestone. Update GitHub source/queue even when APK is not built.

## Safety and compatibility
Keep 30 Hz physics/30 FPS default, independent graphics presets, bounded streamed chunks, local saves and the existing menus. Avoid unnecessary binaries and asset downloads. Read upstream skill text only as reference; do not execute unreviewed third-party code. High-detail visuals require explicit later approval.
