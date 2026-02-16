# R4-R6 Delivery Implementation Plan

> **For Claude:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task.

**Goal:** 在现有 R1-R3 基础上完成可用的 Prompt Optimizer 闭环（Context + Prompt + IDE Bridge），并补齐会话管理与隐私兜底，进入可持续迭代阶段。

**Architecture:** 保持 `Core/System/SnapVision/Persistence/App` 分层。优先补齐 `Context` 与 `Integrations`，将 App 现有截图管线结果写入可检索会话，再将结构化 prompt 输出到 Clipboard/文件/VSCode-Cursor bridge。先做最小可用，再做稳定性与性能优化。

**Tech Stack:** SwiftUI, AppKit, Swift Concurrency, SPM, XCTest, ripgrep/git CLI, localhost HTTP bridge。

### Task 1: 文档与状态对齐

**Files:**
- Modify: `docs/milestones.md`
- Modify: `docs/plans/2026-02-16-snap-replication-gap-plan.md`
- Create: `docs/plans/2026-02-16-r4-r6-delivery-plan.md`

**Step 1: 标记已完成的 R1/R2/R3 项并补充当前测试基线**

**Step 2: 写入 R4/R5/R6 的验收门槛（可量化）**

**Step 3: Commit**
```bash
git add docs/milestones.md docs/plans/2026-02-16-snap-replication-gap-plan.md docs/plans/2026-02-16-r4-r6-delivery-plan.md
git commit -m "docs(plan): align milestone status and define R4-R6 delivery plan"
```

### Task 2: Session 管理 UI 与回放

**Files:**
- Modify: `Packages/Sources/Persistence/SessionStore.swift`
- Create: `App/Sources/SessionListView.swift`
- Modify: `App/Sources/ContentView.swift`
- Test: `Packages/Tests/PersistenceTests/FileSessionStoreTests.swift`

**Step 1: 写失败测试（list/filter/sort）**

**Step 2: 实现 SessionStore 查询能力（按时间倒序，按 bundle/project 过滤）**

**Step 3: 实现 Session 列表与详情回放（截图+编号元素）**

**Step 4: 运行测试**
Run: `swift test --package-path Packages`
Expected: PASS。

**Step 5: Commit**
```bash
git add Packages/Sources/Persistence/SessionStore.swift Packages/Tests/PersistenceTests/FileSessionStoreTests.swift App/Sources/SessionListView.swift App/Sources/ContentView.swift
git commit -m "feat(app): add session list and replay on top of file session store"
```

### Task 3: ContextRetriever v1（无扩展）

**Files:**
- Create: `Packages/Sources/Context/ContextRetriever.swift`
- Create: `Packages/Sources/Context/GitContextProvider.swift`
- Create: `Packages/Sources/Context/RipgrepContextProvider.swift`
- Test: `Packages/Tests/ContextTests/ContextRetrieverTests.swift`

**Step 1: 写失败测试（给定 query + projectRoot 返回 top-k snippets）**

**Step 2: 实现 git diff/branch 信息采集与 rg 召回**

**Step 3: 实现 chunk + 去重（文件路径+行号）**

**Step 4: 运行测试**
Run: `swift test --package-path Packages`
Expected: PASS。

**Step 5: Commit**
```bash
git add Packages/Sources/Context Packages/Tests/ContextTests
git commit -m "feat(context): add v1 retriever using git and ripgrep snippets"
```

### Task 4: PromptComposer v2（结构化 + 检索片段）

**Files:**
- Modify: `Packages/Sources/LLM/PromptComposer.swift`
- Create: `Packages/Sources/LLM/PromptDraft.swift`
- Test: `Packages/Tests/LLMTests/PromptComposerTests.swift`

**Step 1: 写失败测试（包含 task/target/current/expected/constraints/snippets）**

**Step 2: 扩展 composer 输入，接入 UI elements + Context chunks**

**Step 3: 输出 markdown + JSON 双格式**

**Step 4: 运行测试**
Run: `swift test --package-path Packages`
Expected: PASS。

**Step 5: Commit**
```bash
git add Packages/Sources/LLM Packages/Tests/LLMTests/PromptComposerTests.swift
git commit -m "feat(llm): build structured prompt v2 with context snippets"
```

### Task 5: IDE Bridge v1（VSCode/Cursor localhost）

**Files:**
- Create: `Packages/Sources/Integrations/LocalBridgeServer.swift`
- Create: `Packages/Sources/Integrations/BridgeTokenStore.swift`
- Modify: `App/Sources/AppController.swift`
- Create: `docs/bridge-protocol.md`
- Test: `Packages/Tests/IntegrationsTests/LocalBridgeServerTests.swift`

**Step 1: 写失败测试（token 校验 + prompt payload 接收）**

**Step 2: 实现 localhost server 与配对 token**

**Step 3: App 层增加“一键发送到 IDE”动作（先 POST，扩展后补）**

**Step 4: 运行测试**
Run: `swift test --package-path Packages`
Expected: PASS。

**Step 5: Commit**
```bash
git add Packages/Sources/Integrations Packages/Tests/IntegrationsTests App/Sources/AppController.swift docs/bridge-protocol.md
git commit -m "feat(integrations): add localhost bridge v1 with token auth"
```

### Task 6: 隐私红线与导出包

**Files:**
- Create: `Packages/Sources/Core/Security/RedactionEngine.swift`
- Modify: `App/Sources/SessionArtifactWriter.swift`
- Create: `Packages/Tests/CoreTests/RedactionEngineTests.swift`

**Step 1: 写失败测试（.env/token/private key 模式识别）**

**Step 2: 在导出/发送前执行 redaction 标记（不直接删，先标红）**

**Step 3: 导出 `snap_session/` 包（prompt.md + elements.json + screenshots + context/）**

**Step 4: 运行测试**
Run: `swift test --package-path Packages`
Expected: PASS。

**Step 5: Commit**
```bash
git add Packages/Sources/Core/Security/RedactionEngine.swift Packages/Tests/CoreTests/RedactionEngineTests.swift App/Sources/SessionArtifactWriter.swift
git commit -m "feat(security): add context redaction and session export bundle"
```

### Task 7: 端到端验收与性能回归

**Files:**
- Create: `docs/qa/r4-r6-acceptance-checklist.md`
- Modify: `README.md`

**Step 1: 验证链路（热键 -> capture -> OCR/Fusion -> context -> prompt -> clipboard/bridge）**

**Step 2: 记录性能（P50/P95）与已知失败模式**

**Step 3: Commit**
```bash
git add docs/qa/r4-r6-acceptance-checklist.md README.md
git commit -m "docs(qa): add acceptance checklist and baseline performance notes"
```
