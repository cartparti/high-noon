#!/usr/bin/env bash
# Export a version for a claude.ai page: no service worker, and the game's
# .pck data embedded in index.html (the page host does not serve .pck files).
# Usage: tools/build_claude_page.sh /path/to/Godot_v4.8-stable_linux.x86_64
set -euo pipefail
GODOT="${1:?path to the Godot 4.8 binary}"
cd "$(dirname "$0")/.."
mkdir -p builds/claude-page
"$GODOT" --headless --path . --import >/dev/null 2>&1 || true
"$GODOT" --headless --path . --export-release "Web (Claude page)"
python3 - <<'PY'
import base64
d = "builds/claude-page/"
s = open(d + "index.html").read()
pck = base64.b64encode(open(d + "index.pck", "rb").read()).decode()
s = s.replace("const engine = new Engine(GODOT_CONFIG);",
    "GODOT_CONFIG.onProgress = function (c, t) { if (window.__hnProgress) window.__hnProgress(c, t); };\nconst engine = new Engine(GODOT_CONFIG);", 1)
a = s.index("\t\tengine.startGame({")
b = s.index("}, displayFailureNotice);", a) + len("}, displayFailureNotice);")
s = s[:a] + """\t\twindow.__hnProgress = function (current, total) {
\t\t\tif (current > 0 && total > 0) { statusProgress.value = current; statusProgress.max = total; }
\t\t};
\t\t// The game's data pack is embedded (base64) because the page host serves no .pck files.
\t\tconst pck = Uint8Array.from(atob(document.getElementById('game-pack').textContent.trim()), (c) => c.charCodeAt(0));
\t\tengine.init('index').then(() => {
\t\t\tengine.preloadFile(pck.buffer, 'index.pck');
\t\t\treturn engine.start({ 'args': ['--main-pack', 'index.pck'] });
\t\t}).then(() => { setStatusMode('hidden'); }, displayFailureNotice);""" + s[b:]
s = s.replace('<script src="index.js"></script>',
    '<script id="game-pack" type="application/octet-stream">' + pck + '</script>\n\t\t<script src="index.js"></script>', 1)
s = s.replace('<title>High Noon: Anatomy of a Duel</title>', '<title>High Noon: Anatomy of a Duel</title>\n\t\t<meta name="claude:search" content="A pixel-art western duel game. Wait for the bell, then tap or click to shoot the outlaw before he draws. Hits cut to a slow-motion anatomical cross-section of the wound. Reaction-time quick-draw game made in Godot.">', 1)
open(d + "index.html", "w").write(s)
PY
rm -f builds/claude-page/index.pck
echo "Claude page build ready in builds/claude-page/"
