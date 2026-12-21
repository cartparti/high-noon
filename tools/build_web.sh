#!/usr/bin/env bash
# Export the installable web version into docs/ (served by GitHub Pages).
# Usage: tools/build_web.sh /path/to/Godot_v4.8-stable_linux.x86_64
set -euo pipefail
GODOT="${1:?path to the Godot 4.8 binary}"
cd "$(dirname "$0")/.."
"$GODOT" --headless --path . --import >/dev/null 2>&1 || true
"$GODOT" --headless --path . --export-release Web
# Let a new version take over as soon as it has downloaded, instead of waiting
# for every open copy of the game to be closed.
sed -i "s|event.waitUntil(caches.open(CACHE_NAME).then((cache) => cache.addAll(CACHED_FILES)));|event.waitUntil(caches.open(CACHE_NAME).then((cache) => cache.addAll(CACHED_FILES)).then(() => self.skipWaiting()));|" docs/index.service.worker.js
grep -q skipWaiting docs/index.service.worker.js || { echo "service worker patch failed" >&2; exit 1; }
touch docs/.gdignore
echo "Web build ready in docs/"
