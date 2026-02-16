# Vision-Mixed Foundation Implementation Plan

> **For Claude:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task.

**Goal:** 在空仓库中建立 Swift 原生 Snap-Free 的第一阶段可运行骨架，默认按 Vision 混合路径设计（AX + Vision + Fusion）。

**Architecture:** 采用 Monorepo + Swift Package 分层。`App` 负责 UI 与依赖注入；`Core` 放模型与用例协议；`System` 负责截图/AX；`Vision` 负责检测与 OCR 协议与占位实现；`Context/LLM/Integrations/Persistence` 提供后续扩展位。首阶段打通“创建 Session 与 Prompt 草案”的端到端调用链。

**Tech Stack:** Swift 5.10+, SwiftUI, AppKit, Swift Package Manager, XCTest, Git。

### Task 1: 初始化仓库与目录结构

**Files:**
- Create: `README.md`
- Create: `App/SnapFree.xcodeproj/project.pbxproj`
- Create: `Packages/Package.swift`
- Create: `Packages/Sources/*`
- Create: `Packages/Tests/*`

**Step 1: 写基础测试（Core Session 模型）**
- Create: `Packages/Tests/CoreTests/SessionTests.swift`

**Step 2: 运行测试确认失败**
Run: `swift test --package-path Packages`
Expected: FAIL，缺少 Core 模型定义。

**Step 3: 实现最小 Core 模型通过测试**
- Create: `Packages/Sources/Core/Models/*.swift`
- Create: `Packages/Sources/Core/UseCases/*.swift`

**Step 4: 运行测试确认通过**
Run: `swift test --package-path Packages`
Expected: PASS。

**Step 5: Commit**
```bash
git add README.md Packages
 git commit -m "feat(core): bootstrap package layout and session models"
```

### Task 2: 实现 Vision 混合协议骨架

**Files:**
- Create: `Packages/Sources/System/*`
- Create: `Packages/Sources/Vision/*`
- Create: `Packages/Sources/Persistence/*`

**Step 1: 写失败测试（Fusion 合并逻辑）**
- Create: `Packages/Tests/VisionTests/FusionEngineTests.swift`

**Step 2: 运行测试确认失败**
Run: `swift test --package-path Packages`
Expected: FAIL，缺少 FusionEngine。

**Step 3: 实现最小 FusionEngine + Stub 服务**
- Create: `Packages/Sources/Vision/FusionEngine.swift`
- Create: `Packages/Sources/System/AXIndexer.swift`
- Create: `Packages/Sources/Vision/VisionDetector.swift`

**Step 4: 运行测试确认通过**
Run: `swift test --package-path Packages`
Expected: PASS。

**Step 5: Commit**
```bash
git add Packages
 git commit -m "feat(vision): add hybrid detection interfaces and fusion engine"
```

### Task 3: App 入口与 Prompt Composer 打通

**Files:**
- Create: `App/Sources/*`
- Create: `Packages/Sources/LLM/PromptComposer.swift`
- Create: `Packages/Tests/LLMTests/PromptComposerTests.swift`

**Step 1: 写失败测试（Prompt 模板包含目标元素）**

**Step 2: 运行测试确认失败**
Run: `swift test --package-path Packages`
Expected: FAIL。

**Step 3: 实现 PromptComposer 与 Demo orchestrator**

**Step 4: 运行测试确认通过**
Run: `swift test --package-path Packages`
Expected: PASS。

**Step 5: Commit**
```bash
git add App Packages
 git commit -m "feat(app): wire session orchestration and prompt draft generation"
```

### Task 4: 文档与下一阶段接口

**Files:**
- Create: `docs/architecture.md`
- Create: `docs/milestones.md`

**Step 1: 编写 P0-P2 实现现状与 P3 进入条件**
**Step 2: Commit**
```bash
git add docs
 git commit -m "docs: add architecture and milestone checkpoints"
```
