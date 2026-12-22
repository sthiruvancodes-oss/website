#!/usr/bin/env bash
# Syntax-compile every Luau module (no Roblox Studio required).
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"
fail=0
count=0
while IFS= read -r -d '' f; do
	count=$((count + 1))
	if ! luau-compile --only-parse "$f" >/dev/null; then
		echo "FAIL parse $f" >&2
		fail=1
	elif ! luau-compile -O2 "$f" >/dev/null; then
		echo "FAIL compile $f" >&2
		fail=1
	else
		echo "ok   $f"
	fi
done < <(find src -name '*.luau' -print0 | sort -z)
if [[ "$fail" -ne 0 ]]; then
	echo "Luau compile failed" >&2
	exit 1
fi
echo "Compiled $count Luau files."
if command -v rojo >/dev/null; then
	rojo sourcemap default.project.json --output /tmp/hotlot-sourcemap.json
	echo "Rojo sourcemap ok."
fi
