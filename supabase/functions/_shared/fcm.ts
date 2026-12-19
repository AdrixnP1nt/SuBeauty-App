interface ServiceAccount {
  project_id: string;
  client_email: string;
  private_key: string;
}

export interface FcmMessage {
  token: string;
  title: string;
  body: string;
}

export interface FcmSendResult {
  sent: number;
  failed: number;
  skipped: boolean;
  errors: string[];
}

function base64UrlEncode(input: Uint8Array | string): string {
  const bytes = typeof input === 'string'
    ? new TextEncoder().encode(input)
    : input;
  let binary = '';
  for (let i = 0; i < bytes.length; i++) {
    binary += String.fromCharCode(bytes[i]);
  }
  return btoa(binary).replace(/\+/g, '-').replace(/\//g, '_').replace(/=+$/, '');
}

function pemToArrayBuffer(pem: string): ArrayBuffer {
  const cleaned = pem
    .replace(/-----BEGIN PRIVATE KEY-----/g, '')
    .replace(/-----END PRIVATE KEY-----/g, '')
    .replace(/\s+/g, '');
  const binary = atob(cleaned);
  const bytes = new Uint8Array(binary.length);
  for (let i = 0; i < binary.length; i++) {
    bytes[i] = binary.charCodeAt(i);
  }
  return bytes.buffer;
}

async function getAccessToken(sa: ServiceAccount): Promise<string> {
  const now = Math.floor(Date.now() / 1000);
  const header = base64UrlEncode(JSON.stringify({ alg: 'RS256', typ: 'JWT' }));
  const claim = base64UrlEncode(
    JSON.stringify({
      iss: sa.client_email,
      scope: 'https://www.googleapis.com/auth/firebase.messaging',
      aud: 'https://oauth2.googleapis.com/token',
      iat: now,
      exp: now + 3600,
    }),
  );
  const signingInput = `${header}.${claim}`;
  const key = await crypto.subtle.importKey(
    'pkcs8',
    pemToArrayBuffer(sa.private_key),
    { name: 'RSASSA-PKCS1-v1_5', hash: 'SHA-256' },
    false,
    ['sign'],
  );
  const sig = await crypto.subtle.sign(
    'RSASSA-PKCS1-v1_5',
    key,
    new TextEncoder().encode(signingInput),
  );
  const jwt = `${signingInput}.${base64UrlEncode(new Uint8Array(sig))}`;

  const tokenRes = await fetch('https://oauth2.googleapis.com/token', {
    method: 'POST',
    headers: { 'Content-Type': 'application/x-www-form-urlencoded' },
    body: new URLSearchParams({
      grant_type: 'urn:ietf:params:oauth:grant-type:jwt-bearer',
      assertion: jwt,
    }),
  });

  if (!tokenRes.ok) {
    throw new Error(`oauth_token_failed_${tokenRes.status}`);
  }

  const data = await tokenRes.json() as { access_token?: string };
  if (!data.access_token) {
    throw new Error('oauth_token_missing');
  }
  return data.access_token;
}

export function normalizeSingle<T>(value: T | T[] | null | undefined): T | null {
  if (!value) return null;
  return Array.isArray(value) ? (value[0] ?? null) : value;
}

export async function sendFcmMessages(messages: FcmMessage[]): Promise<FcmSendResult> {
  if (messages.length === 0) {
    return { sent: 0, failed: 0, skipped: false, errors: [] };
  }

  const raw = Deno.env.get('FCM_SERVICE_ACCOUNT_JSON');
  if (!raw) {
    return {
      sent: 0,
      failed: 0,
      skipped: true,
      errors: ['missing_FCM_SERVICE_ACCOUNT_JSON'],
    };
  }

  let sa: ServiceAccount;
  try {
    sa = JSON.parse(raw) as ServiceAccount;
  } catch {
    return {
      sent: 0,
      failed: messages.length,
      skipped: true,
      errors: ['invalid_FCM_SERVICE_ACCOUNT_JSON'],
    };
  }

  if (!sa.project_id || !sa.client_email || !sa.private_key) {
    return {
      sent: 0,
      failed: messages.length,
      skipped: true,
      errors: ['incomplete_FCM_SERVICE_ACCOUNT_JSON'],
    };
  }

  let accessToken: string;
  try {
    accessToken = await getAccessToken(sa);
  } catch (err) {
    return {
      sent: 0,
      failed: messages.length,
      skipped: false,
      errors: [err instanceof Error ? err.message : 'oauth_error'],
    };
  }

  const endpoint = `https://fcm.googleapis.com/v1/projects/${sa.project_id}/messages:send`;
  let sent = 0;
  let failed = 0;
  const errors: string[] = [];

  for (const msg of messages) {
    try {
      const res = await fetch(endpoint, {
        method: 'POST',
        headers: {
          Authorization: `Bearer ${accessToken}`,
          'Content-Type': 'application/json',
        },
        body: JSON.stringify({
          message: {
            token: msg.token,
            notification: {
              title: msg.title,
              body: msg.body,
            },
            android: {
              priority: 'HIGH',
              notification: {
                sound: 'default',
              },
            },
          },
        }),
      });
      if (res.ok) {
        sent++;
      } else {
        failed++;
        errors.push(`fcm_http_${res.status}`);
      }
    } catch {
      failed++;
      errors.push('fcm_network_error');
    }
  }

  return { sent, failed, skipped: false, errors };
}
