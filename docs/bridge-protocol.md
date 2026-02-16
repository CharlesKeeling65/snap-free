# Local Bridge Protocol v1

Base URL: `http://127.0.0.1:8765`

## Pairing

- `GET /v1/pair`
- Response:

```json
{
  "endpoint": "http://127.0.0.1:8765",
  "token": "<bearer-token>"
}
```

## Health

- `GET /health`
- Response: `{"status":"ok"}`

## Push prompt payload

- `POST /v1/prompt`
- Header: `Authorization: Bearer <token>`
- Body:

```json
{
  "sessionID": "uuid-string",
  "prompt": "markdown prompt text",
  "createdAt": "2026-02-16T21:20:00Z"
}
```

- Success: `200 {"status":"accepted"}`

## Get latest prompt payload

- `GET /v1/prompt/latest`
- Header: `Authorization: Bearer <token>`
- Success: `200` + `BridgePromptPayload`
- Not found: `404 {"error":"not_found"}`
- Unauthorized: `401 {"error":"unauthorized"}`
