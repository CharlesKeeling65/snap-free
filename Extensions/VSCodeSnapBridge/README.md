# Snap Free Bridge (VSCode/Cursor)

Minimal extension to consume prompt payloads from Snap-Free local bridge.

## Features

- `Snap Bridge: Pair`
  - Calls `GET /v1/pair`
  - Saves endpoint + bearer token in extension global state
- `Snap Bridge: Pull Latest Prompt`
  - Calls `GET /v1/prompt/latest` with bearer token
  - Caches the latest payload in global state
- `Snap Bridge: Insert Latest Prompt`
  - Pulls latest payload and inserts prompt text into active editor
  - If no active editor, opens a new markdown document

## Bridge endpoint

Default endpoint is `http://127.0.0.1:8765`.

## Local development

```bash
cd Extensions/VSCodeSnapBridge
npm install
npm run build
```

Then open this folder in VSCode/Cursor and run `F5` (Extension Development Host).

## Notes

- Pairing token is stored locally in extension global state.
- If token rotates in Snap-Free app, run `Snap Bridge: Pair` again.
