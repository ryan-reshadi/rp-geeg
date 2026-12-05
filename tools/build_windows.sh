#!/usr/bin/env bash
# Packages the Windows build. Export templates are not part of the project, so this
# checks for them first and explains exactly what to install when they are missing.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
PRESET="${PRESET:-Windows Desktop}"
OUT="${OUT:-$ROOT/build/RPGeeg.exe}"

if [ -z "${GODOT:-}" ]; then
	for candidate in \
		"/c/Users/ryanr/Downloads/Godot_v4.7.2-stable_win64.exe/Godot_v4.7.2-stable_win64_console.exe" \
		"$(command -v godot 2>/dev/null || true)" \
		"$(command -v godot4 2>/dev/null || true)"; do
		if [ -n "$candidate" ] && [ -x "$candidate" ]; then
			GODOT="$candidate"
			break
		fi
	done
fi

if [ -z "${GODOT:-}" ]; then
	echo "Godot 4 executable not found. Set GODOT=/path/to/godot." >&2
	exit 2
fi

VERSION="$("$GODOT" --version 2>/dev/null | sed -E 's/^([0-9]+\.[0-9]+\.[0-9]+).*/\1/')"
VERSION="${VERSION:-4.7.2}"
TEMPLATES="${TEMPLATES:-${APPDATA:-$HOME/.local/share}/Godot/export_templates/${VERSION}.stable}"

if [ ! -d "$TEMPLATES" ]; then
	cat >&2 <<EOF
Export templates are missing for Godot ${VERSION}.

Install them from the editor (Editor > Manage Export Templates > Download and Install),
or drop the template files into:
  $TEMPLATES

Then re-run: bash tools/build_windows.sh
EOF
	exit 3
fi

mkdir -p "$(dirname "$OUT")"
"$GODOT" --headless --path "$ROOT" --export-release "$PRESET" "$OUT"
echo "Built $OUT"
