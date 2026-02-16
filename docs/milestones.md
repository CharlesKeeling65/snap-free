# Milestones

## Completed today (2026-02-16)

- P0/P1 foundation scaffold with package modules and session artifacts.
- Vision mixed baseline:
  - `IndexedElement` model
  - `FusionEngine` (AX + Vision overlap merge)
  - detector/indexer stubs
- Prompt optimizer foundation:
  - structured prompt sections
  - target element references (`#id`)
- App skeleton and orchestrator preview path.
- R1 product entry baseline:
  - Menu Bar entry (`MenuBarExtra`)
  - Overlay dock (`NSPanel`, all-spaces, full-screen auxiliary)
  - Permission guide UI and permission-mode fallback in app flow
- Test suite and TDD cycle for core, vision fusion, prompt composition.

## Next execution slice

1. Replace `StubAXIndexer` with real AX traversal and coordinate mapping.
2. Add capture service (region/window/fullscreen) and persist artifacts to session folder.
3. Implement vision detector adapter (cloud multimodal first), then OCR enrichment.
4. Add session store (`Persistence`) and session list UI.
5. Add VSCode/Cursor localhost bridge protocol.

## Acceptance gates for next slice

- Smart screenshot pipeline returns:
  - raw capture
  - fused elements
  - annotated preview
- End-to-end prompt generation finishes under 2 seconds on cached context.
- Permission-denied flows degrade gracefully (AX-off / vision-only).
