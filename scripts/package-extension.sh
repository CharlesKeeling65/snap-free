#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
EXT_DIR="$ROOT_DIR/Extensions/VSCodeSnapBridge"
OUT_DIR="$ROOT_DIR/build/extension"

usage() {
  cat <<USAGE
Usage:
  scripts/package-extension.sh [options]

Options:
  --extension-dir <path>   Extension directory (default: ./Extensions/VSCodeSnapBridge)
  --output-dir <path>      Output directory (default: ./build/extension)
  -h, --help               Show help.
USAGE
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --extension-dir)
      EXT_DIR="$2"
      shift 2
      ;;
    --output-dir)
      OUT_DIR="$2"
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

if [[ ! -f "$EXT_DIR/package.json" ]]; then
  echo "Cannot find package.json in extension directory: $EXT_DIR" >&2
  exit 1
fi

mkdir -p "$OUT_DIR"

if [[ -f "$EXT_DIR/package-lock.json" ]]; then
  npm --prefix "$EXT_DIR" ci
else
  npm --prefix "$EXT_DIR" install
fi

npm --prefix "$EXT_DIR" run build

EXT_VERSION="$(node -p "require('$EXT_DIR/package.json').version")"
EXT_NAME="$(node -p "require('$EXT_DIR/package.json').name")"
OUT_FILE="$OUT_DIR/${EXT_NAME}-${EXT_VERSION}.vsix"

npx --yes @vscode/vsce package --packagePath "$OUT_FILE" --cwd "$EXT_DIR"

echo "VSIX created: $OUT_FILE"
