# Milestones

## Completed today (2026-02-16)

- R1 完成：
  - Menu Bar entry + Overlay Dock (`NSPanel`) 已打通。
  - Overlay Dock 支持拖拽与位置持久化。
  - 权限引导支持状态徽标与重试检测。
- R2 完成：
  - 选区截图交互层（透明遮罩 + 拖拽）已实现。
  - 截图结果会写入 session artifact 与 file session index。
- R3 基础完成：
  - AX 实索引 + 坐标映射。
  - Gemini `generateContent` provider 已接入。
  - OCR（Vision framework）接入 pipeline。
  - Fusion v2（文本优先与去重）已接入并有测试覆盖。
- 测试基线：
  - `swift test --package-path Packages` 17 tests passing。

## Next execution slice

1. R4: ContextRetriever v1（git diff + rg + chunk）与 PromptComposer v2。
2. R4: Session 列表/回放 UI（基于当前 file session store）。
3. R5: VSCode/Cursor localhost bridge v1（token 配对 + prompt 投递）。
4. R6: 隐私 redaction（`.env`/token/key 模式）与导出包。
5. 端到端 QA：热键触发到 IDE 投递全链路验收。

## Acceptance gates for next slice

- 热键 -> capture -> AX/Vision/OCR/Fusion -> annotated preview 稳定可复现。
- 结构化 prompt 必须包含 `Task/Target/Current/Expected/Constraints/Snippets`。
- Context 采集与 prompt 生成在常规仓库下 P50 < 3s。
- 权限拒绝场景有明确降级路径（vision-only / blocked）并在 UI 可见。
