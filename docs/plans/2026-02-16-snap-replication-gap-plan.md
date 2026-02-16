# Snap-Free Replication Gap Plan (2026-02-16)

## 1) 初始完整目标（你最初定义）

- P0: Menu Bar + Overlay Dock + 全局热键 + 权限引导
- P1: 截图系统（选区/窗口/全屏）+ 会话落盘
- P2: Smart Screenshot v0（AX 树 + 编号）
- P3: Smart Screenshot v1（Vision/OCR 融合）
- P4: Prompt Optimizer + 上下文检索 + 编辑器集成 + 会话管理

## 2) 当前完成情况（更新于 2026-02-16 21:00）

### 已完成

- 架构骨架与核心模型：`Core` / `Session` artifacts。
- R1 入口完成：
  - Menu Bar + Overlay Dock（`NSPanel`）
  - Dock 可拖拽 + 位置持久化
  - 权限引导（状态徽标 + 重试）
- R2 基础完成：
  - 选区截图交互（透明遮罩 + 拖拽）
  - `SessionArtifactWriter` + `FileSessionStore` 落盘
- R3 基础完成：
  - AX 真实索引（窗口遍历、角色过滤、坐标映射）
  - `SmartScreenshotPipeline`（capture + AX + Vision + OCR + Fusion v2）
  - OCR（Vision framework）接入 App 管线
- Vision provider：
  - 通用 `CloudVisionDetector`
  - Google `GeminiVisionDetector` (`generateContent` + schema JSON)
- App 层闭环：
  - 热键监听（`Cmd+Shift+2`）
  - 权限状态机与降级（hybrid / vision-only / blocked）
  - 预览编号图与元素列表
- 测试现状：`swift test --package-path Packages` 17 tests 全通过。

### 部分完成

- Prompt Optimizer: 已有结构化模板生成，但未接入上下文检索/RAG。
- 会话管理: 已有落盘能力，缺少会话列表、筛选、回放 UI。

### 未完成

- OCR 质量评估与标注避让细化（当前已有 OCR + Fusion v2，但未完成质量基线）。
- VSCode/Cursor 扩展桥接、配对认证、发送 prompt。
- ContextRetriever（git diff + rg + chunk）与 RAG 入参控制。
- Persistence（SQLite/GRDB 可选升级）与 session 清理策略。
- 隐私红线（.env/token 自动脱敏）和导出包。

## 3) 差距评估

- P0: 约 95%（入口形态已成型，细节仍需回归）
- P1: 约 85%（截图+落盘完成，窗口选择/回放体验待补）
- P2: 约 80%（AX 索引已落地，覆盖与稳定性待验证）
- P3: 约 75%（Gemini+OCR+Fusion v2 已接入，质量评估待补）
- P4: 约 25%（Prompt 模板有，Context/Bridge/会话管理待做）

## 4) 下一阶段复刻计划（建议执行顺序）

### R4 (3-4 天): Prompt Optimizer v2（无扩展优先）

- ContextRetriever v1：`git diff` + `ripgrep` + chunk 去重。
- PromptComposer v2：结构化段落 + context snippets + 引用行号。
- 会话详情支持重新生成 prompt。

验收：用户输入一句需求 + 编号元素，可生成可直接复制到 IDE 的高质量 prompt。

### R5 (2-3 天): IDE Bridge v1（VSCode/Cursor）

- 本地 localhost bridge + token 配对。
- App 一键发送 prompt payload。
- 协议文档与错误码定义。

验收：可将当前 session prompt 一键推送到扩展端并显示成功/失败状态。

### R6 (2-3 天): 隐私与可交付性补齐

- RedactionEngine（`.env`/token/key 模式）接入导出与发送前检查。
- 导出 `snap_session/` 交付包。
- 清理策略（按体积/时间）。

验收：导出内容可审计、可复现，敏感信息可见且被标记或剔除。

## 5) 当前风险与优先兜底

- 风险 1：Context 检索过量导致 prompt 噪声与 token 膨胀。
- 风险 2：Gemini 输出 JSON 稳定性与速率限制。
- 风险 3：IDE bridge 配对流程与安全性设计不足会影响可用性。

兜底优先级：先做 R4（高质量 prompt）> R5（IDE 投递）> R6（隐私与交付）。
