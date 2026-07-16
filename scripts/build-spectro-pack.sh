#!/usr/bin/env sh
set -eu

ROOT_DIR=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
PACKS_DIR="$ROOT_DIR/packs"
CHARTS_DIR="$ROOT_DIR/charts"
DIST_DIR="$ROOT_DIR/dist/spectro-packs"
WORK_DIR="$ROOT_DIR/dist/.spectro-pack-build"

usage() {
  cat <<EOF
Usage: scripts/build-spectro-pack.sh [PACK_NAME|--all]

Builds Spectro Cloud Palette pack archives into:
  dist/spectro-packs/

If no PACK_NAME is provided, all packs under packs/ are built.
EOF
}

cleanup() {
  rm -rf "$WORK_DIR"
}
trap cleanup EXIT

command -v helm >/dev/null 2>&1 || {
  printf 'error: helm is required\n' >&2
  exit 1
}

pack_version() {
  awk -F'"' '/"version":/ { print $4; exit }' "$1/pack.json"
}

copy_optional_file() {
  source_file="$1"
  target_file="$2"
  if [ -f "$source_file" ]; then
    cp "$source_file" "$target_file"
  fi
}

build_pack() {
  pack_name="$1"
  pack_source_dir="$PACKS_DIR/$pack_name"
  chart_dir="$CHARTS_DIR/$pack_name"

  if [ ! -f "$pack_source_dir/pack.json" ]; then
    printf 'error: pack not found: %s\n' "$pack_name" >&2
    exit 1
  fi

  if [ ! -d "$chart_dir" ]; then
    printf 'error: chart not found for pack: %s\n' "$pack_name" >&2
    exit 1
  fi

  version=$(pack_version "$pack_source_dir")
  pack_dir="$WORK_DIR/$pack_name-$version"
  chart_build_dir="$WORK_DIR/chart-src/$pack_name"

  mkdir -p "$pack_dir/charts" "$DIST_DIR"

  cp "$pack_source_dir/pack.json" "$pack_dir/pack.json"
  cp "$pack_source_dir/values.yaml" "$pack_dir/values.yaml"
  copy_optional_file "$pack_source_dir/README.md" "$pack_dir/README.md"
  copy_optional_file "$pack_source_dir/presets.yaml" "$pack_dir/presets.yaml"
  copy_optional_file "$pack_source_dir/schema.yaml" "$pack_dir/schema.yaml"
  copy_optional_file "$pack_source_dir/logo.png" "$pack_dir/logo.png"

  mkdir -p "$(dirname "$chart_build_dir")"
  cp -R "$chart_dir" "$chart_build_dir"
  if awk '/^dependencies:/ { found = 1 } END { exit found ? 0 : 1 }' "$chart_build_dir/Chart.yaml"; then
    helm dependency build "$chart_build_dir" >/dev/null
  fi

  helm package "$chart_build_dir" --destination "$pack_dir/charts" >/dev/null

  (
    cd "$WORK_DIR"
    tar -czf "$DIST_DIR/$pack_name-$version.tar.gz" "$pack_name-$version"
  )

  printf '%s\n' "$DIST_DIR/$pack_name-$version.tar.gz"
}

if [ "${1:-}" = "-h" ] || [ "${1:-}" = "--help" ]; then
  usage
  exit 0
fi

cleanup
mkdir -p "$WORK_DIR" "$DIST_DIR"

if [ $# -eq 0 ] || [ "${1:-}" = "--all" ]; then
  for pack_dir in "$PACKS_DIR"/*; do
    [ -d "$pack_dir" ] || continue
    build_pack "$(basename "$pack_dir")"
  done
else
  build_pack "$1"
fi
