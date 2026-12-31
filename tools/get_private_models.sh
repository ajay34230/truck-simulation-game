#!/usr/bin/env bash
# Copies the free models that may be used in the game but not published on their own (Quaternius,
# see docs/ASSET_LICENSES.md) into the project. Git ignores the folder. Run it before a build;
# without it the game still runs, only without animals.
#   bash tools/get_private_models.sh [folder with models-game]
set -euo pipefail
cd "$(dirname "$0")/.."
from="${1:-/mnt/project-files/truck-game/free-assets/models-game}/animals"
[ -d "$from" ] || { echo "No animal models at $from" >&2; exit 1; }
mkdir -p assets/models/animals
for name in cow_brown bull donkey horse dog_brown dog_husky deer goat; do
	if [ -f "$from/$name.glb" ]; then cp "$from/$name.glb" assets/models/animals/; echo "$name"; fi
done
