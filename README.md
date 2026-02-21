# snap-free

A Swift-native (SwiftUI + AppKit) Snap-like workflow toolkit for capture, UI indexing, prompt generation, and IDE bridge integration.

一个基于 Swift 原生（SwiftUI + AppKit）的 Snap 风格工作流工具，支持截图、UI 索引、Prompt 生成与编辑器桥接。

---

## 1) Features / 功能概览

### Capture & Smart Screenshot / 截图与智能识别
- Overlay Dock (`NSPanel`) with draggable persistent position.
- Global hotkey trigger + region selection overlay.
- Hybrid pipeline:
  - AX tree indexing + coordinate mapping
  - Vision provider (Gemini `generateContent`)
  - OCR (Vision framework)
  - Fusion v2 (dedupe + text priority)

- 悬浮 Dock（可拖拽、记忆位置）
- 全局快捷键触发与选区截图
- 混合识别管线（AX + Vision + OCR + Fusion）

### Sessions & Prompt / 会话与 Prompt
- Session artifact persistence and replay.
- Prompt draft output in Markdown + JSON.
- One-click send to local IDE bridge.

- 会话落盘与回放
- Prompt 以 Markdown + JSON 双格式输出
- 一键发送到本地 IDE Bridge

### Security & Retention / 安全与清理
- Redaction for tokens/secrets/private keys before export/send.
- `snap_session` export bundle with redaction manifest.
- Retention cleanup by age + total size (Sessions/Exports).
- Retention policy configurable and persisted.

- 导出/发送前自动脱敏（token/secret/private key）
- 导出 `snap_session` 包并记录脱敏清单
- 按时间+体积自动清理
- 清理策略可配置并持久化

### VSCode/Cursor Bridge Extension / VSCode/Cursor 插件
- Pair with local bridge.
- Pull latest prompt.
- Insert latest prompt into editor.

- 与本地 Bridge 配对
- 拉取最新 prompt
- 直接插入编辑器

---

## 2) Repository Layout / 仓库结构

- `App/Sources`: macOS app source
- `Packages/`: Swift package modules + tests
- `Extensions/VSCodeSnapBridge`: VSCode/Cursor extension
- `scripts/`: local build/package scripts
- `.github/workflows/release.yml`: CI + release pipeline
- `docs/`: plans and architecture docs

---

## 3) Requirements / 环境要求

- macOS 13+
- Xcode 15+
- Swift 5.10+
- Node.js 18+
- Optional: Gemini API key (`GEMINI_API_KEY`)

---

## Quick Start (5 Minutes) / 首次上手 5 分钟

### EN
1. Clone and enter repository:
```bash
git clone https://github.com/<your-org>/snap-free.git
cd snap-free
```
2. Validate core packages:
```bash
swift test --package-path Packages
```
3. Build editor extension:
```bash
scripts/package-extension.sh
```
4. Install generated VSIX from `build/extension/` in VSCode/Cursor.
5. Start your local app target, capture once, then run:
   - `Snap Bridge: Pair`
   - `Snap Bridge: Pull Latest Prompt`
   - `Snap Bridge: Insert Latest Prompt`

### 中文
1. 克隆仓库并进入目录：
```bash
git clone https://github.com/<your-org>/snap-free.git
cd snap-free
```
2. 先跑包测试确认基础可用：
```bash
swift test --package-path Packages
```
3. 打包编辑器插件：
```bash
scripts/package-extension.sh
```
4. 在 VSCode/Cursor 中安装 `build/extension/` 里的 VSIX。
5. 启动本地 App，先完成一次截图，再执行：
   - `Snap Bridge: Pair`
   - `Snap Bridge: Pull Latest Prompt`
   - `Snap Bridge: Insert Latest Prompt`

---

## 4) Clone & Setup / 克隆与初始化

```bash
git clone https://github.com/<your-org>/snap-free.git
cd snap-free
```

### Swift package tests / 包测试

```bash
swift test --package-path Packages
```

### Extension dependencies / 插件依赖

```bash
cd Extensions/VSCodeSnapBridge
npm install
npm run build
```

---

## 5) Run App Locally / 本地运行 App

This repository currently stores app source under `App/Sources`. If your repo does not include an `.xcodeproj`/`.xcworkspace`, create or wire a local macOS target that includes these sources and links package products:

- `Core`
- `System`
- `SnapVision`
- `Context`
- `LLM`
- `Persistence`
- `Integrations`

当前仓库包含 `App/Sources` 代码；如果未提交 Xcode 工程文件，请在本地创建/接入 macOS target，并链接以上 package 产品。

Optional environment variables / 可选环境变量：
- `GEMINI_API_KEY`
- `GEMINI_MODEL` (default `gemini-2.5-flash`)
- `GEMINI_UI_PROMPT`

---

## 6) Permissions / 权限说明

Grant in macOS System Settings:
- Screen Recording
- Accessibility

Fallback behavior:
- Screen permission denied: capture blocked
- Accessibility denied: vision-only mode

系统设置中需要授权：
- 屏幕录制
- 辅助功能

未授权时会自动降级或阻断。

---

## 7) Build DMG / 生成 DMG

### Recommended script / 推荐脚本

```bash
# Option A: use existing .app
scripts/build-dmg.sh --app-path ./build/SnapFree.app

# Option B: build from xcode scheme
scripts/build-dmg.sh --scheme SnapFree --project App/SnapFree.xcodeproj
# or
scripts/build-dmg.sh --scheme SnapFree --workspace App/SnapFree.xcworkspace
```

Output:
- `build/SnapFree.dmg`

---

## 8) Package Editor Extension (.vsix) / 导出编辑器插件

```bash
scripts/package-extension.sh
```

Output:
- `build/extension/<extension-name>-<version>.vsix`

Install in VSCode/Cursor:
- Command Palette -> `Extensions: Install from VSIX...`

在 VSCode/Cursor 中通过命令面板安装 VSIX。

---

## 9) Extension Commands / 插件命令

- `Snap Bridge: Pair`
- `Snap Bridge: Pull Latest Prompt`
- `Snap Bridge: Insert Latest Prompt`

Bridge protocol reference / 协议说明：
- `docs/bridge-protocol.md`

---

## 10) Sessions & Exports / 会话与导出目录

Default app data root:
- `~/Library/Application Support/snap-free`

Subfolders:
- `Sessions/`
- `Exports/`

默认会话数据目录如上。

---

## 11) Retention Settings / 清理策略设置

Configurable in:
- Main window Retention Settings
- Menu Bar Retention Settings

Fields:
- Session retention days
- Export retention days
- Max storage (GB)

支持在主窗口与菜单栏中配置：
- 会话保留天数
- 导出保留天数
- 最大存储空间（GB）

---

## 12) GitHub Actions Release / GitHub 自动发布

Workflow:
- `.github/workflows/release.yml`

It runs:
- Swift package tests
- Extension packaging
- Optional DMG build
- GitHub Release asset upload

### Repository Variables / 仓库变量

Configure in GitHub repo settings (Actions Variables):
- `APP_SCHEME` (required for DMG build)
- `APP_PROJECT_PATH` (optional)
- `APP_WORKSPACE_PATH` (optional)
- `DMG_NAME` (optional, default `SnapFree`)

If `APP_SCHEME` is not set, DMG step is skipped while VSIX release still works.

未配置 `APP_SCHEME` 时会跳过 DMG 构建，但 VSIX 发布仍可进行。

### Trigger release / 发布触发

```bash
git tag v0.1.0
git push origin v0.1.0
```

Or run manually via `workflow_dispatch`.

也可以在 GitHub Actions 页面手动触发。
