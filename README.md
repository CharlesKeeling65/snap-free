# snap-free

Swift native (SwiftUI + AppKit) Snap-like workflow toolkit.

## Features

### Capture and indexing
- Overlay Dock (`NSPanel`) with draggable persistent position.
- Global hotkey capture flow.
- Region selection overlay (rubber-band).
- Smart Screenshot pipeline:
  - AX tree indexing + coordinate mapping.
  - Vision provider (Gemini `generateContent`).
  - OCR (Vision framework).
  - Fusion v2 (dedupe + text priority AX/OCR/Vision).

### Sessions and outputs
- Session artifact persistence (capture/elements/prompt).
- Session list + replay in app UI.
- Prompt draft output in Markdown + JSON.
- One-click send to local IDE bridge.

### Integrations
- Local bridge server (`127.0.0.1:8765`) with token pairing:
  - `GET /v1/pair`
  - `GET /v1/prompt/latest`
  - `POST /v1/prompt`
- VSCode/Cursor extension (`Extensions/VSCodeSnapBridge`) for pairing and prompt insertion.

### Security and retention
- Redaction engine for tokens/secrets/private keys before export/send.
- `snap_session` export package with manifest and redaction metadata.
- Retention cleanup by age and total size for `Sessions/` and `Exports/`.
- Retention policy configurable and persisted (main window + Menu Bar).

## Repository layout

- App sources: `/Users/wyb/File/Programming/Git_Code/snap-free/App/Sources`
- Swift packages: `/Users/wyb/File/Programming/Git_Code/snap-free/Packages`
- Bridge extension: `/Users/wyb/File/Programming/Git_Code/snap-free/Extensions/VSCodeSnapBridge`
- Docs: `/Users/wyb/File/Programming/Git_Code/snap-free/docs`

## Requirements

- macOS 13+
- Xcode 15+ (for App target build/run)
- Swift 5.10+ (for package tests)
- Node.js 18+ (for VSCode/Cursor extension)
- Optional: Gemini API key (`GEMINI_API_KEY`)

## Permissions (first run)

Grant in System Settings:
- Screen Recording
- Accessibility

The app has fallback modes:
- Screen denied: blocked capture.
- Accessibility denied: vision-only path.

## Local development

### 1) Run package tests

```bash
cd /Users/wyb/File/Programming/Git_Code/snap-free
swift test --package-path Packages
```

### 2) Run the app

Current repository contains app source files under `App/Sources`, but does not commit an `.xcodeproj`/`.xcworkspace` file.

Use your local macOS App target/workspace that includes these sources and links package products:
- `Core`
- `System`
- `SnapVision`
- `Context`
- `LLM`
- `Persistence`
- `Integrations`

Environment variables (optional):
- `GEMINI_API_KEY`
- `GEMINI_MODEL` (default: `gemini-2.5-flash`)
- `GEMINI_UI_PROMPT`

## Build app and package DMG

Once your local Xcode project/scheme is set (example scheme name `SnapFree`):

### 1) Archive and export `.app`

```bash
cd /Users/wyb/File/Programming/Git_Code/snap-free
xcodebuild \
  -scheme SnapFree \
  -configuration Release \
  -archivePath build/SnapFree.xcarchive \
  archive
```

Then export app from archive (Xcode Organizer or `xcodebuild -exportArchive` with an ExportOptions plist) so you get:

`build/SnapFree.app`

### 2) Create DMG (hdiutil)

```bash
mkdir -p build/dmg-root
cp -R build/SnapFree.app build/dmg-root/
hdiutil create \
  -volname "SnapFree" \
  -srcfolder build/dmg-root \
  -ov \
  -format UDZO \
  build/SnapFree.dmg
```

Output:
- `build/SnapFree.dmg`

### Script shortcut

You can use:

```bash
cd /Users/wyb/File/Programming/Git_Code/snap-free
scripts/build-dmg.sh --scheme SnapFree --project App/SnapFree.xcodeproj
```

## VSCode/Cursor bridge extension

Path:
- `/Users/wyb/File/Programming/Git_Code/snap-free/Extensions/VSCodeSnapBridge`

### 1) Build extension

```bash
cd /Users/wyb/File/Programming/Git_Code/snap-free/Extensions/VSCodeSnapBridge
npm install
npm run build
```

### 2) Run in development host

- Open this folder in VSCode/Cursor.
- Press `F5` (uses `.vscode/launch.json`).

### 3) Package/export plugin (`.vsix`)

```bash
cd /Users/wyb/File/Programming/Git_Code/snap-free/Extensions/VSCodeSnapBridge
npx @vscode/vsce package
```

Output:
- `snap-free-bridge-0.0.1.vsix`

### Script shortcut

```bash
cd /Users/wyb/File/Programming/Git_Code/snap-free
scripts/package-extension.sh
```

Install VSIX:
- VSCode/Cursor command: `Extensions: Install from VSIX...`

### 4) Extension commands

- `Snap Bridge: Pair`
- `Snap Bridge: Pull Latest Prompt`
- `Snap Bridge: Insert Latest Prompt`

## Local bridge protocol

See:
- `/Users/wyb/File/Programming/Git_Code/snap-free/docs/bridge-protocol.md`

## Session artifacts and exports

App data root:
- `~/Library/Application Support/snap-free`

Subfolders:
- `Sessions/` per-capture working artifacts.
- `Exports/` exported `snap_session_*` bundles.

## Retention settings

Configurable in:
- Main window `Retention Settings`
- Menu Bar `Retention Settings`

Fields:
- Session retention days
- Export retention days
- Max storage (GB)

Saved via `UserDefaults`, consumed by automatic cleanup after persist/export and by manual cleanup action.

## GitHub Actions release pipeline

Workflow file:
- `/Users/wyb/File/Programming/Git_Code/snap-free/.github/workflows/release.yml`

It does:
- Run Swift package tests.
- Build and package VSCode/Cursor extension (`.vsix`).
- Optionally build DMG on macOS runner (only if repository variables are configured).
- Publish GitHub Release and upload built assets.

### Required/optional repository variables

Configure in GitHub repository settings (`Settings -> Secrets and variables -> Actions -> Variables`):
- `APP_SCHEME` (required for DMG build)
- `APP_PROJECT_PATH` (optional, use with `.xcodeproj`)
- `APP_WORKSPACE_PATH` (optional, use with `.xcworkspace`)
- `DMG_NAME` (optional, default `SnapFree`)

If `APP_SCHEME` is not set, workflow still releases VSIX and skips DMG build.

### Triggering release

- Push tag:
  - `git tag v0.1.0`
  - `git push origin v0.1.0`
- Or run manually from GitHub Actions (`workflow_dispatch`), optionally providing `release_tag`.
