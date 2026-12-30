# AI developer operating guide

- Read PROJECT.md and docs/STATUS.md first; query docs/knowledge_graph.json before opening scripts. Read only relevant modules and tests, not the entire repository.
- Work in small reviewable increments. No repeated whole-project scanning or unnecessary rewrites; preserve public APIs and save compatibility.
- Current scope: v0.3 ten-region low-poly trial (owner approved nine additional regions after testing v0.2). Prioritize driving, collision, bridge/traffic and cockpit quality plus Android testing; no realistic graphics until explicit approval.
- Strict budget: no paid services or assets; offline game, Compatibility renderer, 30 FPS target. Preserve fixed simulation ticks across graphics presets. Use original or license-verified assets.
- Keep menus functional: a visible setting must affect a real supported game system; hide unsupported features. Maintain safe-area support, touch controls and destructive-action confirmations.
- Run tools/test.sh before milestone builds. Record failures honestly. Do not claim physical device performance from headless tests. Build APK only for milestones.
- Update docs/STATUS.md, PROJECT.md, docs/KNOWN_ISSUES.md, relevant subsystem docs and benchmark evidence. Run python3 tools/update_graph.py when scripts change. Commit coherently, never commit keys, user saves, cache or APK build products.
- Split delegated tasks by subsystem and avoid duplicated repository reads if the owner asks for agents. The project graph is the local zero-dependency equivalent of an incremental code knowledge graph.
