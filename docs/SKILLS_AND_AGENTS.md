# Skills and agents used for this game

The owner asked on 31 December 2026: "Also the github should have l skills and agents used here". This page lists every one. Agents and skills are plain text files with instructions. An AI that cannot load them by itself opens the file and reads it: the part between the two `---` lines says what it is for, the rest is what to do.

The game does not need any of them to run or to be built. The owner's rules in [HANDOFF.md](../HANDOFF.md) and [AGENTS.md](../AGENTS.md) come before every skill.

## Agents, in `.claude/agents/`

Roles written for this game. Give an AI one role for one step, together with the step's row in PHASE_QUEUE.md or docs/realism/PLAN.md.

| Agent | For | Use it when |
|---|---|---|
| [coordinator](../.claude/agents/coordinator.md) | Owns the work list, splits work into small steps, accepts only with test results | Planning, handing out and closing steps |
| [token-saver](../.claude/agents/token-saver.md) | Strict gate on wasted work | Before a step that reads much, starts helpers or takes many pictures |
| [researcher](../.claude/agents/researcher.md) | Facts with sources, reads only | A number or a rule from real life is missing |
| [deep-researcher](../.claude/agents/deep-researcher.md) | Free models, pictures and sounds with licence and page | A realism step needs something from outside |
| [designer](../.claude/agents/designer.md) | Menus, controls, gauges | Anything a player reads or presses |
| [mechanical-engineer](../.claude/agents/mechanical-engineer.md) | Gears, torque, springs, brakes, wear, rollover | Changes in how a truck drives |
| [parts-upgrades](../.claude/agents/parts-upgrades.md) | Upgrades must change the driving, parts must wear and recover | truck.gd, part_service.gd, economy.gd or the garage changes |
| [realistic-graphics](../.claude/agents/realistic-graphics.md) | Light, land, models and pictures of the realism phase | Steps of docs/realism/PLAN.md marked graphics, roads and nature, or truck and cabin |

## Skills included as files, in `.claude/skills/`

Copied unchanged, each with its licence file.

| Skill | For | Use it here when | Maker, licence |
|---|---|---|---|
| [using-superpowers](../.claude/skills/using-superpowers/SKILL.md) | How to find and use the skills below | Start of a session | Jesse Vincent, MIT |
| [writing-plans](../.claude/skills/writing-plans/SKILL.md) | A plan in small steps before the code | A new phase or a change over several files | Jesse Vincent, MIT |
| [executing-plans](../.claude/skills/executing-plans/SKILL.md) | Working through such a plan with checkpoints | Steps of docs/realism/PLAN.md | Jesse Vincent, MIT |
| [systematic-debugging](../.claude/skills/systematic-debugging/SKILL.md) | Find the cause before the repair | A test fails or a picture looks wrong | Jesse Vincent, MIT |
| [verification-before-completion](../.claude/skills/verification-before-completion/SKILL.md) | No "done" without a fresh check | Before every commit | Jesse Vincent, MIT |
| [dispatching-parallel-agents](../.claude/skills/dispatching-parallel-agents/SKILL.md) | Several independent jobs side by side | Only when it clearly saves usage, see the token-saver | Jesse Vincent, MIT |
| [caveman](../.claude/skills/caveman/SKILL.md) | Very short working notes, saves usage | Between steps; never in files, reports to the owner or game texts | Julius Brussee, Apache 2.0 with an MIT file |

Superpowers has more skills than these six: https://github.com/obra/superpowers

## Only listed, not copied

| Skill | For | Why not a file | Where |
|---|---|---|---|
| graphify | A map of the code, so fewer files must be read | The copy at hand has no licence file. The game has its own small one for GDScript: `python3 tools/update_graph.py` writes docs/knowledge_graph.json | https://github.com/Graphify-Labs/graphify |
| Godot Agent Skills (physics, performance) | Fixed-step physics, measuring before speeding up | Read once for v0.6, taken over as rules in docs/DEVELOPMENT_WORKFLOW.md | https://github.com/EL4CTEO/godot-skills |
| Skills built into the owner's Claude app | Task pages, documents, pictures of web pages | Belong to the app, all rights reserved | in the app |

Web 3D skills (Three.js, React) are installed in the owner's account too. This game is made with Godot, so none of them was used.
