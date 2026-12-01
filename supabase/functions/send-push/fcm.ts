// Sending through Firebase Cloud Messaging (FCM) HTTP v1.
//
// FCM wants a short-lived Google OAuth access token. We make one from the
// Firebase service account (the FIREBASE_SERVICE_ACCOUNT secret): sign a
// JWT with its private key, then swap it at Google's token endpoint. Web
// Crypto (built into Deno) does the signing, so no npm package is needed.

interface ServiceAccount {
  project_id: string;
  client_email: string;
  private_key: string;
  token_uri?: string;
}

export interface FcmMessage {
  title: string;
  body: string;
  // FCM data values must be strings.
  data: Record<string, string>;
}

/** What happened to one token. */
export type SendResult = "sent" | "dead_token" | "failed";

const scope = "https://www.googleapis.com/auth/firebase.messaging";

// Kept while this function instance stays warm, so a burst of calls signs
// in to Google once instead of every time.
let cachedToken: { value: string; expiresAt: number } | null = null;

function readServiceAccount(): ServiceAccount {
  const raw = Deno.env.get("FIREBASE_SERVICE_ACCOUNT");
  if (!raw) throw new Error("FIREBASE_SERVICE_ACCOUNT is not set");
  const account = JSON.parse(raw) as ServiceAccount;
  if (!account.project_id || !account.client_email || !account.private_key) {
    throw new Error("FIREBASE_SERVICE_ACCOUNT is missing fields");
  }
  return account;
}

function base64Url(bytes: Uint8Array): string {
  let text = "";
  for (const byte of bytes) text += String.fromCharCode(byte);
  return btoa(text).replace(/\+/g, "-").replace(/\//g, "_").replace(/=+$/, "");
}

function base64UrlJson(value: unknown): string {
  return base64Url(new TextEncoder().encode(JSON.stringify(value)));
}

// The private key comes as PEM text ("-----BEGIN PRIVATE KEY----- ...").
// Web Crypto wants the raw bytes inside it.
async function importPrivateKey(pem: string): Promise<CryptoKey> {
  const body = pem
    .replace(/-----BEGIN PRIVATE KEY-----/, "")
    .replace(/-----END PRIVATE KEY-----/, "")
    .replace(/\s+/g, "");
  const der = Uint8Array.from(atob(body), (c) => c.charCodeAt(0));
  return await crypto.subtle.importKey(
    "pkcs8",
    der,
    { name: "RSASSA-PKCS1-v1_5", hash: "SHA-256" },
    false,
    ["sign"],
  );
}

async function getAccessToken(account: ServiceAccount): Promise<string> {
  const now = Math.floor(Date.now() / 1000);
  if (cachedToken && cachedToken.expiresAt - 60 > now) {
    return cachedToken.value;
  }

  const tokenUri = account.token_uri ?? "https://oauth2.googleapis.com/token";
  const unsigned = base64UrlJson({ alg: "RS256", typ: "JWT" }) + "." +
    base64UrlJson({
      iss: account.client_email,
      scope,
      aud: tokenUri,
      iat: now,
      exp: now + 3600,
    });
  const key = await importPrivateKey(account.private_key);
  const signature = new Uint8Array(
    await crypto.subtle.sign(
      "RSASSA-PKCS1-v1_5",
      key,
      new TextEncoder().encode(unsigned),
    ),
  );
  const assertion = unsigned + "." + base64Url(signature);

  const response = await fetch(tokenUri, {
    method: "POST",
    headers: { "Content-Type": "application/x-www-form-urlencoded" },
    body: new URLSearchParams({
      grant_type: "urn:ietf:params:oauth:grant-type:jwt-bearer",
      assertion,
    }),
  });
  if (!response.ok) {
    throw new Error(`Google sign-in failed: ${response.status}`);
  }
  const json = await response.json();
  cachedToken = {
    value: json.access_token,
    expiresAt: now + (json.expires_in ?? 3600),
  };
  return cachedToken.value;
}

/** Signs in to Google. Throws if the service account is wrong. */
export async function createSender() {
  const account = readServiceAccount();
  const accessToken = await getAccessToken(account);
  const url =
    `https://fcm.googleapis.com/v1/projects/${account.project_id}/messages:send`;

  /** Sends [message] to one device token. Never throws. */
  return async function send(
    token: string,
    message: FcmMessage,
  ): Promise<SendResult> {
    try {
      const response = await fetch(url, {
        method: "POST",
        headers: {
          "Authorization": `Bearer ${accessToken}`,
          "Content-Type": "application/json",
        },
        body: JSON.stringify({
          message: {
            token,
            notification: { title: message.title, body: message.body },
            data: message.data,
            android: {
              // Shown straight away, even when the phone is dozing.
              priority: "HIGH",
              // The channel MainActivity.kt creates.
              notification: { channel_id: "reddify_alerts" },
            },
          },
        }),
      });
      if (response.ok) return "sent";
      return isDeadToken(response.status, await response.text())
        ? "dead_token"
        : "failed";
    } catch (_) {
      return "failed";
    }
  };
}

// FCM's answers that mean "this token will never work again": the app was
// uninstalled (404 UNREGISTERED), the token belongs to another Firebase
// project (403 SENDER_ID_MISMATCH), or it isn't a token at all (400 with
// "registration token" in the message). Other 400s are our mistake, so
// the token is kept.
function isDeadToken(status: number, body: string): boolean {
  if (status === 404) return true;
  if (status === 403 && body.includes("SENDER_ID_MISMATCH")) return true;
  if (status === 400 && body.includes("registration token")) return true;
  return false;
}
