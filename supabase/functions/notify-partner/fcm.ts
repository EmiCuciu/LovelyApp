import type { Sender } from "./handler.ts";

type ServiceAccount = {
  project_id: string;
  client_email: string;
  private_key: string;
  token_uri: string;
};

export const scope = "https://www.googleapis.com/auth/firebase.messaging";

export const message = (token: string) => ({
  message: {
    token,
    data: { type: "perspective" },
    android: { priority: "HIGH" },
  },
});

const encoder = new TextEncoder();

const base64Url = (bytes: Uint8Array) =>
  btoa(String.fromCharCode(...bytes))
    .replaceAll("+", "-")
    .replaceAll("/", "_")
    .replaceAll("=", "");

const encodeJson = (value: unknown) =>
  base64Url(encoder.encode(JSON.stringify(value)));

const assertion = async (account: ServiceAccount, now: number) => {
  const key = await crypto.subtle.importKey(
    "pkcs8",
    Uint8Array.from(
      atob(account.private_key.replace(/-----[^-]+-----|\s/g, "")),
      (character) => character.charCodeAt(0),
    ),
    { name: "RSASSA-PKCS1-v1_5", hash: "SHA-256" },
    false,
    ["sign"],
  );
  const issuedAt = Math.floor(now / 1000);
  const unsigned = `${encodeJson({ alg: "RS256", typ: "JWT" })}.${
    encodeJson({
      iss: account.client_email,
      scope,
      aud: account.token_uri,
      iat: issuedAt,
      exp: issuedAt + 3600,
    })
  }`;
  const signature = await crypto.subtle.sign(
    key.algorithm.name,
    key,
    encoder.encode(unsigned),
  );
  return `${unsigned}.${base64Url(new Uint8Array(signature))}`;
};

const expiryMarginMs = 60_000;

export const createFcm = (
  encodedAccount: string,
  fetcher: typeof fetch = fetch,
  now: () => number = Date.now,
): Sender => {
  let cached: Promise<{ value: string; expiresAt: number }> | null = null;

  const grant = async (account: ServiceAccount) => {
    const requestedAt = now();
    const response = await fetcher(account.token_uri, {
      method: "POST",
      body: new URLSearchParams({
        grant_type: "urn:ietf:params:oauth:grant-type:jwt-bearer",
        assertion: await assertion(account, requestedAt),
      }),
    });
    if (!response.ok) {
      throw new Error(`token request failed: ${response.status}`);
    }
    const { access_token: value, expires_in: seconds } = await response.json();
    return { value, expiresAt: requestedAt + seconds * 1000 - expiryMarginMs };
  };

  const accessToken = async (account: ServiceAccount) => {
    const current = await cached?.catch(() => null);
    if (current && now() < current.expiresAt) return current.value;
    cached = grant(account);
    return (await cached).value;
  };

  return {
    async send(token) {
      const account: ServiceAccount = JSON.parse(atob(encodedAccount.trim()));
      const response = await fetcher(
        `https://fcm.googleapis.com/v1/projects/${account.project_id}/messages:send`,
        {
          method: "POST",
          headers: {
            Authorization: `Bearer ${await accessToken(account)}`,
            "Content-Type": "application/json",
          },
          body: JSON.stringify(message(token)),
        },
      );
      if (response.ok) return "sent";
      if (response.status === 404) return "unregistered";
      throw new Error(`send failed: ${response.status}`);
    },
  };
};
