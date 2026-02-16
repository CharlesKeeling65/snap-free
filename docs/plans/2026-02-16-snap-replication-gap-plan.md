# Snap-Free Replication Gap Plan (2026-02-16)

## 1) 初始完整目标（你最初定义）

- P0: Menu Bar + Overlay Dock + 全局热键 + 权限引导
- P1: 截图系统（选区/窗口/全屏）+ 会话落盘
- P2: Smart Screenshot v0（AX 树 + 编号）
- P3: Smart Screenshot v1（Vision/OCR 融合）
- P4: Prompt Optimizer + 上下文检索 + 编辑器集成 + 会话管理

## 2) 当前完成情况（截至 2026-02-16）

### 已完成

- 架构骨架与核心模型：`Core` / `Session` artifacts。
- AX 真实索引基础：前台窗口遍历、角色过滤、坐标映射。
- 截图基础：`CGWindowList` 前台窗口/区域截图服务。
- 融合链路：`SmartScreenshotPipeline`（capture + AX + Vision + Fusion）。
- Vision provider：
  - 通用 `CloudVisionDetector`
  - Google `GeminiVisionDetector` (`generateContent` + schema JSON)
- App 层最小闭环：
  - 热键监听（`Cmd+Shift+2`）
  - 权限状态机与降级（hybrid / vision-only / blocked）
  - 预览编号图与元素列表
- 测试现状：`swift test` 13 tests 全通过。

### 部分完成

- Prompt Optimizer: 已有结构化模板生成，但尚未接入上下文检索/RAG。
- 会话管理: 仅模型存在，尚未持久化/列表 UI。

### 未完成

- Overlay Dock（`NSPanel` all-spaces）与 Menu Bar 主交互。
- 选区交互式截图 UI（rubber-band）与窗口选择器。
- OCR 融合和冲突消解（当前仅 AX+Vision）。
- VSCode/Cursor 扩展桥接、配对认证、发送 prompt。
- Persistence（SQLite/GRDB）与 session 资产目录治理。
- 隐私红线（.env/token 自动脱敏）和导出包。

## 3) 差距评估

- P0: 约 55%（热键和权限有，Dock/MenuBar 未完成）
- P1: 约 45%（截图能力有，交互和落盘缺失）
- P2: 约 60%（AX 索引/映射有，编号稳定性和覆盖面待强化）
- P3: 约 55%（Gemini 接入有，OCR 与更强融合策略缺）
- P4: 约 20%（仅 prompt 模板基础）

## 4) 下一阶段复刻计划（建议执行顺序）

### R1 (1-2 天): 产品入口成型

- Menu Bar app 与 `NSPanel` Overlay Dock。
- Dock 按钮触发 `SmartScreenshotPipeline`，显示预览。
- 权限引导页（屏幕录制/辅助功能）+ 状态重试。

验收：全屏与多屏下可见且不抢焦点，权限缺失时可解释降级。

### R2 (2-3 天): 截图与会话基础产品化

- 选区截图交互（透明遮罩 + 拖拽）。
- SessionStore（SQLite + 文件资产目录）写入 capture/elements/prompt。
- 会话列表与回看。

验收：每次触发都可生成可回放会话，不崩溃、不丢数据。

### R3 (3-4 天): Smart Screenshot v1 完整化

- OCR（Vision 框架）补全文本。
- Fusion v2（IOU + 文本优先级 + 重复抑制 + 标签避让）。
- 识别质量评估集（Finder/Safari/Cursor/Chrome）。

验收：跨原生/Electron/网页场景可稳定输出可用编号。

### R4 (4-6 天): Prompt Optimizer 与编辑器闭环

- ContextRetriever：git diff + ripgrep + chunk。
- PromptComposer v2：接入检索片段与约束模板。
- VSCode/Cursor bridge（localhost + token 配对）一键发送。

验收：截图到“可直接投喂 IDE”全链路 <= 10 秒。

## 5) 当前风险与优先兜底

- 风险 1：App 入口目前是窗口原型，尚未验证真实 Menu Bar 生命周期。
- 风险 2：Gemini 输出稳定性受 prompt/schema 影响，需加重试与格式修复。
- 风险 3：权限被拒绝场景缺少可视化引导与直达系统设置。

兜底优先级：先做 R1（入口）> R2（会话落盘）> R3（质量）> R4（闭环）。
