#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
OUTPUT_DIR="$ROOT_DIR/build"
DMG_NAME="SnapFree"
APP_PATH=""
SCHEME=""
PROJECT_PATH=""
WORKSPACE_PATH=""

usage() {
  cat <<USAGE
Usage:
  scripts/build-dmg.sh [options]

Options:
  --app-path <path>        Existing .app path to package into DMG.
  --scheme <name>          Xcode scheme name (used when --app-path is not provided).
  --project <path>         .xcodeproj path (optional with --workspace).
  --workspace <path>       .xcworkspace path (optional with --project).
  --output-dir <path>      Output directory (default: ./build).
  --dmg-name <name>        DMG volume/file name (default: SnapFree).
  -h, --help               Show help.

Examples:
  scripts/build-dmg.sh --app-path ./build/SnapFree.app
  scripts/build-dmg.sh --scheme SnapFree --project App/SnapFree.xcodeproj
USAGE
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --app-path)
      APP_PATH="$2"
      shift 2
      ;;
    --scheme)
      SCHEME="$2"
      shift 2
      ;;
    --project)
      PROJECT_PATH="$2"
      shift 2
      ;;
    --workspace)
      WORKSPACE_PATH="$2"
      shift 2
      ;;
    --output-dir)
      OUTPUT_DIR="$2"
      shift 2
      ;;
    --dmg-name)
      DMG_NAME="$2"
      shift 2
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    *)
      echo "Unknown option: $1" >&2
      usage
      exit 1
      ;;
  esac
done

mkdir -p "$OUTPUT_DIR"

resolve_app_path() {
  if [[ -n "$APP_PATH" ]]; then
    if [[ ! -d "$APP_PATH" || "${APP_PATH##*.}" != "app" ]]; then
      echo "--app-path must point to an existing .app bundle" >&2
      exit 1
    fi
    printf '%s\n' "$APP_PATH"
    return 0
  fi

  if [[ -z "$SCHEME" ]]; then
    echo "Provide --app-path or --scheme (+ --project/--workspace)." >&2
    exit 1
  fi

  local derived_data="$OUTPUT_DIR/DerivedData"
  rm -rf "$derived_data"

  local xcode_args=(
    -scheme "$SCHEME"
    -configuration Release
    -derivedDataPath "$derived_data"
    build
  )

  if [[ -n "$WORKSPACE_PATH" ]]; then
    xcode_args=( -workspace "$WORKSPACE_PATH" "${xcode_args[@]}" )
  elif [[ -n "$PROJECT_PATH" ]]; then
    xcode_args=( -project "$PROJECT_PATH" "${xcode_args[@]}" )
  else
    echo "When using --scheme, provide either --project or --workspace." >&2
    exit 1
  fi

  xcodebuild "${xcode_args[@]}"

  local built_app
  built_app="$(find "$derived_data/Build/Products/Release" -maxdepth 1 -name '*.app' | head -n 1 || true)"
  if [[ -z "$built_app" ]]; then
    echo "Failed to locate built .app bundle in $derived_data/Build/Products/Release" >&2
    exit 1
  fi

  printf '%s\n' "$built_app"
}

APP_BUNDLE_PATH="$(resolve_app_path)"

STAGE_DIR="$OUTPUT_DIR/dmg-root"
DMG_PATH="$OUTPUT_DIR/${DMG_NAME}.dmg"
rm -rf "$STAGE_DIR"
mkdir -p "$STAGE_DIR"
cp -R "$APP_BUNDLE_PATH" "$STAGE_DIR/"

hdiutil create \
  -volname "$DMG_NAME" \
  -srcfolder "$STAGE_DIR" \
  -ov \
  -format UDZO \
  "$DMG_PATH"

echo "DMG created: $DMG_PATH"
