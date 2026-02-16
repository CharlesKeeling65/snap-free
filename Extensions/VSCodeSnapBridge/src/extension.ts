import * as http from 'http';
import * as https from 'https';
import * as vscode from 'vscode';

const DEFAULT_ENDPOINT = 'http://127.0.0.1:8765';
const ENDPOINT_KEY = 'snapBridge.endpoint';
const TOKEN_KEY = 'snapBridge.token';
const LATEST_PROMPT_KEY = 'snapBridge.latestPrompt';

interface BridgePairing {
  endpoint: string;
  token: string;
}

interface BridgePromptPayload {
  sessionID: string;
  prompt: string;
  createdAt: string;
}

interface HttpResult {
  status: number;
  body: string;
}

export function activate(context: vscode.ExtensionContext) {
  context.subscriptions.push(
    vscode.commands.registerCommand('snapBridge.pair', async () => {
      await pairWithBridge(context);
    }),
    vscode.commands.registerCommand('snapBridge.pullLatestPrompt', async () => {
      const payload = await pullLatestPrompt(context);
      if (payload) {
        vscode.window.showInformationMessage(`Snap Bridge: pulled ${payload.sessionID.slice(0, 8)}...`);
      }
    }),
    vscode.commands.registerCommand('snapBridge.insertLatestPrompt', async () => {
      const payload = (await pullLatestPrompt(context)) ?? (await getStoredLatestPrompt(context));
      if (!payload) {
        vscode.window.showWarningMessage('Snap Bridge: no prompt available. Run "Snap Bridge: Pull Latest Prompt" first.');
        return;
      }
      await insertPrompt(payload.prompt);
    })
  );
}

export function deactivate() {
  return;
}

async function pairWithBridge(context: vscode.ExtensionContext): Promise<void> {
  const existingEndpoint = context.globalState.get<string>(ENDPOINT_KEY) ?? DEFAULT_ENDPOINT;
  const endpoint = await vscode.window.showInputBox({
    title: 'Snap Bridge Endpoint',
    value: existingEndpoint,
    prompt: 'Enter local bridge endpoint exposed by Snap-Free app',
    ignoreFocusOut: true
  });

  if (!endpoint) {
    return;
  }

  try {
    const response = await requestJson('GET', `${trimTrailingSlash(endpoint)}/v1/pair`);
    if (response.status < 200 || response.status >= 300) {
      throw new Error(`Pair failed (${response.status})`);
    }

    const parsed = JSON.parse(response.body) as BridgePairing;
    await context.globalState.update(ENDPOINT_KEY, parsed.endpoint);
    await context.globalState.update(TOKEN_KEY, parsed.token);

    vscode.window.showInformationMessage(`Snap Bridge paired: ${parsed.endpoint} (${parsed.token.slice(0, 8)}...)`);
  } catch (error) {
    vscode.window.showErrorMessage(`Snap Bridge pair failed: ${(error as Error).message}`);
  }
}

async function pullLatestPrompt(context: vscode.ExtensionContext): Promise<BridgePromptPayload | undefined> {
  const endpoint = context.globalState.get<string>(ENDPOINT_KEY) ?? DEFAULT_ENDPOINT;
  const token = context.globalState.get<string>(TOKEN_KEY);
  if (!token) {
    const action = await vscode.window.showWarningMessage(
      'Snap Bridge is not paired yet.',
      'Pair now'
    );
    if (action === 'Pair now') {
      await pairWithBridge(context);
      return pullLatestPrompt(context);
    }
    return undefined;
  }

  try {
    const response = await requestJson('GET', `${trimTrailingSlash(endpoint)}/v1/prompt/latest`, {
      Authorization: `Bearer ${token}`
    });

    if (response.status === 404) {
      vscode.window.showInformationMessage('Snap Bridge: no prompt received yet.');
      return undefined;
    }

    if (response.status === 401) {
      const action = await vscode.window.showWarningMessage('Snap Bridge token invalid.', 'Re-pair');
      if (action === 'Re-pair') {
        await pairWithBridge(context);
      }
      return undefined;
    }

    if (response.status < 200 || response.status >= 300) {
      throw new Error(`Pull failed (${response.status})`);
    }

    const payload = JSON.parse(response.body) as BridgePromptPayload;
    await context.globalState.update(LATEST_PROMPT_KEY, payload);
    return payload;
  } catch (error) {
    vscode.window.showErrorMessage(`Snap Bridge pull failed: ${(error as Error).message}`);
    return undefined;
  }
}

async function getStoredLatestPrompt(context: vscode.ExtensionContext): Promise<BridgePromptPayload | undefined> {
  return context.globalState.get<BridgePromptPayload>(LATEST_PROMPT_KEY);
}

async function insertPrompt(prompt: string): Promise<void> {
  const editor = vscode.window.activeTextEditor;
  if (editor) {
    await editor.edit((editBuilder) => {
      editBuilder.insert(editor.selection.active, prompt);
    });
    return;
  }

  const doc = await vscode.workspace.openTextDocument({
    language: 'markdown',
    content: prompt
  });
  await vscode.window.showTextDocument(doc, { preview: false });
}

function trimTrailingSlash(value: string): string {
  return value.endsWith('/') ? value.slice(0, -1) : value;
}

function requestJson(method: string, target: string, headers: Record<string, string> = {}): Promise<HttpResult> {
  return new Promise((resolve, reject) => {
    const url = new URL(target);
    const client = url.protocol === 'https:' ? https : http;

    const req = client.request(
      {
        method,
        hostname: url.hostname,
        port: url.port,
        path: `${url.pathname}${url.search}`,
        headers,
        timeout: 5000
      },
      (res) => {
        const chunks: Buffer[] = [];
        res.on('data', (chunk: Buffer) => chunks.push(chunk));
        res.on('end', () => {
          resolve({
            status: res.statusCode ?? 0,
            body: Buffer.concat(chunks).toString('utf8')
          });
        });
      }
    );

    req.on('timeout', () => {
      req.destroy(new Error('request timeout'));
    });

    req.on('error', (error) => {
      reject(error);
    });

    req.end();
  });
}
