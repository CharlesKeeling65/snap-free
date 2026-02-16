# snap-free Architecture

## Repo layout

- `App/`: SwiftUI/AppKit app entry and orchestration glue.
- `Packages/`: Swift package modules.
  - `Core`: domain models and stable artifacts.
  - `SnapSystem` (product `System`): OS-facing adapters (AX, capture stubs).
  - `Vision`: mixed detection contracts and fusion engine.
  - `Context`: project scanning context module (placeholder).
  - `LLM`: prompt composition.
  - `Integrations`: editor bridge surface (placeholder).
  - `Persistence`: storage abstraction surface (placeholder).
  - `UIComponents`: reusable SwiftUI components (placeholder).

## Data flow (current foundation)

1. `AXIndexing` and `VisionDetecting` provide raw indexed elements.
2. `FusionEngine` merges overlapping elements with IoU threshold.
3. `PromptComposer` renders a structured prompt markdown.
4. `AppOrchestrator` invokes prompt generation for preview.

## Key design choices

- Vision-mixed baseline starts on day one; AX-only is treated as fallback path.
- Module naming avoids collisions with Apple modules (`SnapSystem` target).
- Prompt output is deterministic and structured before any LLM refinement.
