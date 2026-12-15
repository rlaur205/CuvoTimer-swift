#!/usr/bin/env bash
# Reconstruye el visor y el motor local de mezclas con npm ci && ./build.sh.
set -euo pipefail
cd "$(dirname "$0")"

OUT_DIR="../CuvoTimer/ScrambleEngine"
motor_temporal="$(mktemp -d)"
trap 'rm -rf "$motor_temporal"' EXIT

npx --no-install esbuild src/viewer.js \
    --bundle --format=esm --minify --legal-comments=linked --target=safari17.4 \
    --outfile="$OUT_DIR/viewer.js"

# El módulo principal y el worker comparten chunks. Se sirven desde el mismo origen.
npx --no-install esbuild src/motor.js node_modules/cubing/dist/lib/cubing/chunks/search-worker-entry.js \
    --bundle --splitting --format=esm --minify --legal-comments=linked --target=safari17.4 \
    --entry-names='[name]' --chunk-names='motor-[hash]' --outdir="$motor_temporal"

mkdir -p "$OUT_DIR/motor"
rm -f "$OUT_DIR"/motor/motor-*.js "$OUT_DIR"/motor/*.js.LEGAL.txt
cp "$motor_temporal"/* "$OUT_DIR/motor/"
