#!/usr/bin/env bash
# Copies the free models that may be used in the game but not published on their own (Quaternius,
# see docs/ASSET_LICENSES.md) into the project. Git ignores the folder. Run it before a build;
# without it the game still runs, only without animals.
#   bash tools/get_private_models.sh [folder that holds animals/]
# The files: "Ultimate Animated Animals" by Quaternius, https://quaternius.com/packs/ultimateanimatedanimals.html
# (CC0). Ours are changed: one .glb per animal with the name below, real metres, standing on the
# ground, facing +Z, clips named idle, walk, run and eat. The default folder is the shared folder of
# the project's Claude sessions; anyone else downloads the pack, converts it and names the folder.
set -euo pipefail
cd "$(dirname "$0")/.."
from="${1:-/mnt/project-files/truck-game/free-assets/models-game}/animals"
[ -d "$from" ] || { echo "No animal models at $from. Read the top of this script: where they come from and how to name them." >&2; exit 1; }
mkdir -p assets/models/animals
for name in cow_brown bull donkey horse dog_brown dog_husky deer; do
	if [ -f "$from/$name.glb" ]; then cp "$from/$name.glb" assets/models/animals/; echo "$name"; fi
done
