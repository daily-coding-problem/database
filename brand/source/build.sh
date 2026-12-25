#!/usr/bin/env bash
# Rebuilds brand/banner.png and brand/banner.gif from a fresh run of init.sql.
# Needs flox, node, ffmpeg and a headless Chrome (see README.md beside this file).
set -euo pipefail

src="$(cd "$(dirname "$0")" && pwd)"
root="$(cd "$src/../.." && pwd)"
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT

# The throwaway server listens on 127.0.0.1 only and is deleted when capture ends.
(cd "$root" && flox activate -- bash scripts/with-postgres.sh bash "$src/capture.sh" "$work")
(cd "$src" && npm ci --silent)
node "$src/draw.js" "$work"
ffmpeg -v error -y -f concat -safe 0 -i "$work/frames.txt" \
  -vf "fps=10,split[a][b];[a]palettegen=max_colors=96:stats_mode=diff[p];[b][p]paletteuse=dither=none:diff_mode=rectangle" \
  -loop 0 "$root/brand/banner.gif"
cp "$work/banner.png" "$root/brand/banner.png"
echo "wrote brand/banner.png and brand/banner.gif"
