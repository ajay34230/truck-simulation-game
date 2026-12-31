# Rules for every AI that works on Beyond Roads

> **The realism phase may start.** On 31 December 2026 the owner asked for a test app and wrote about it: "After this start with the realism part". The app was delivered the same day. Work only by [docs/realism/PLAN.md](docs/realism/PLAN.md), one step at a time, in its order, and stop at the points that are his.

**Start:** read [HANDOFF.md](HANDOFF.md) first. It says which branch to use, how to run the tests, what is done and what comes next, and it holds the owner's rules in his own words. Then PROJECT_STATUS.md and the first ready step in PHASE_QUEUE.md, group I. Look up scripts in `docs/knowledge_graph.json` before you open them; do not read the whole repository.

**Roles and skills:** [docs/SKILLS_AND_AGENTS.md](docs/SKILLS_AND_AGENTS.md) lists the agents and skills used for this game and when to use each. They are plain text files in `.claude/`, so any AI can read them.

## Always

1. **Update the progress files with every finished piece of work, in the same commit:** HANDOFF.md, PROJECT_STATUS.md, PHASE_QUEUE.md (row and evidence log), KNOWN_ISSUES.md, TEST_RESULTS.md, PERFORMANCE_REPORT.md when something was measured, README.md when players or readers notice it, and the page in `docs/` for that part. Run `python3 tools/update_graph.py` when a script changed. The owner wants any other AI to be able to carry on from the repository alone.
2. One small step at a time: failing test, change, test passes, commit. `bash tools/test_focus.sh <group>` while working, `bash tools/test_focus.sh all` before a push.
3. Save tokens: plan first, read only what the step needs, short output.
4. Remove no feature and break no save. Old saves must still open (`tests/test_money_and_saves.gd`).
5. A setting that is shown must really do something. Every text a player sees also gets its Hindi line in `scripts/hindi_text.gd`.
6. Write down failures as they are. A test on a computer says nothing about a phone: mark what was never tried on one.
7. Physics runs at 30 steps a second whatever the graphics level. Target 30 pictures a second on a phone with 4 GB, Compatibility renderer, offline, at most 6 road chunks alive.

## Never without the owner's own yes

- Pass one of the owner's stops in docs/realism/PLAN.md (each region, truck and cabin needs his approval).
- Build or send a test app (APK); each one needs its own yes, the one of 31 December 2026 was for v0.7 only, here or through the GitHub workflow. A push to `main` or `v0.6-*` that changes `project.godot` or `.github/workflows/android-trial.yml` starts a build, so do not push those files there.
- Publish a release, merge a pull request, or change what `main` plays. Docs-only commits on main are fine; pull first, because the owner uploads files there himself, and never force-push.
- Make a 3D model or draw a picture with code for the realism phase (making small copies of his pictures or of free files is fine). Search free libraries first (CC0 or another licence that allows a paid game), then ask him.
- Spend money or use a paid service.

## The repository is public

- No keys, signing files, saves, personal details, private links or chat ids, in files or commit messages.
- Animal files by Quaternius stay out (`assets/models/animals/` is ignored by Git). `tools/get_private_models.sh` copies them in for a build.
- Every new asset gets its maker, page and licence in `docs/ASSET_LICENSES.md`.
- Before a public build, test money and pretend adverts must be off: `PUBLIC_BUILD=true bash tools/build_android.sh`.

Team roles for Claude Code are in `.claude/agents/`. How work is split: `docs/DEVELOPMENT_WORKFLOW.md`.
