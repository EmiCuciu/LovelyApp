import { deepStrictEqual, rejects, strictEqual } from "node:assert";
import { generateKeyPairSync, verify } from "node:crypto";
import { test } from "node:test";
import { createFcm, message, scope } from "./fcm.ts";
import { createHandler, type PartnerNotification } from "./handler.ts";

const claims = (...tokens: string[]) =>
  ["d1", "d2"].flatMap((day_id) => tokens.map((token) => ({ day_id, token })));

const fake = (overrides: Partial<PartnerNotification> = {}) => {
  const calls: string[] = [];
  const notification: PartnerNotification = {
    userFor: async (token) => token === "good" ? "u1" : null,
    sender: {
      send: async (token) => {
        calls.push(`send ${token}`);
        if (token === "down") throw new Error("down");
        return token === "gone" ? "unregistered" : "sent";
      },
    },
    claim: async (id) => {
      calls.push(`claim ${id}`);
      return claims("one", "gone");
    },
    release: async (id, days) => void calls.push(`release ${id} ${days}`),
    forgetToken: async (token) => void calls.push(`forget ${token}`),
    ...overrides,
  };
  return { calls, handler: createHandler(notification) };
};

const request = ({ method = "POST", token = "good" } = {}) =>
  new Request("http://localhost/notify-partner", {
    method,
    headers: token ? { Authorization: `Bearer ${token}` } : {},
  });

test("sends to the partner's devices and forgets dead ones", async () => {
  const { calls, handler } = fake();
  strictEqual((await handler(request())).status, 200);
  deepStrictEqual(calls, ["claim u1", "send one", "send gone", "forget gone"]);
});

test("claims nothing for refused or unconfigured requests", async () => {
  const cases: [ReturnType<typeof fake>, Request, number][] = [
    [fake(), request({ method: "GET" }), 405],
    [fake(), request({ token: "" }), 401],
    [fake(), request({ token: "bad" }), 401],
    [fake({ sender: null }), request(), 200],
  ];
  for (const [{ calls, handler }, incoming, status] of cases) {
    strictEqual((await handler(incoming)).status, status);
    deepStrictEqual(calls, []);
  }
});

test("releases the claim only when every send fails", async () => {
  const all = fake({ claim: async () => claims("down") });
  strictEqual((await all.handler(request())).status, 502);
  deepStrictEqual(all.calls, ["send down", "release u1 d1,d2"]);

  const some = fake({ claim: async () => claims("down", "one") });
  strictEqual((await some.handler(request())).status, 502);
  deepStrictEqual(some.calls, ["send down", "send one"]);

  const none = fake({ claim: async () => [] });
  strictEqual((await none.handler(request())).status, 200);
  deepStrictEqual(none.calls, []);
});

test("answers the browser preflight", async () => {
  const response = await fake().handler(request({ method: "OPTIONS" }));
  strictEqual(response.status, 204);
});

const { privateKey, publicKey } = generateKeyPairSync("rsa", {
  modulusLength: 2048,
  privateKeyEncoding: { type: "pkcs8", format: "pem" },
  publicKeyEncoding: { type: "spki", format: "pem" },
});

const account = btoa(JSON.stringify({
  project_id: "demo",
  client_email: "sender@demo.test",
  private_key: privateKey,
  token_uri: "https://oauth.test/token",
}));

const stubFetch = (tokenStatus: number, sendStatus: number) => {
  const requests: [string, RequestInit][] = [];
  const fetcher = (async (url: string, init: RequestInit) => {
    requests.push([url, init]);
    return url.includes("oauth")
      ? Response.json({ access_token: "granted", expires_in: 3600 }, {
        status: tokenStatus,
      })
      : Response.json({}, { status: sendStatus });
  }) as typeof fetch;
  return { requests, fetcher };
};

test("signs the token request and sends a message without content", async () => {
  const { requests, fetcher } = stubFetch(200, 200);
  const sender = createFcm(account, fetcher, () => 1_000_000);
  strictEqual(requests.length, 0);
  strictEqual(await sender.send("device"), "sent");

  const assertion = (requests[0][1].body as URLSearchParams).get("assertion")!;
  const [header, claims, signature] = assertion.split(".");
  strictEqual(
    verify(
      "RSA-SHA256",
      Buffer.from(`${header}.${claims}`),
      publicKey,
      Buffer.from(signature, "base64url"),
    ),
    true,
  );
  deepStrictEqual(JSON.parse(Buffer.from(claims, "base64url").toString()), {
    iss: "sender@demo.test",
    scope,
    aud: "https://oauth.test/token",
    iat: 1000,
    exp: 4600,
  });
  strictEqual(
    requests[1][0],
    "https://fcm.googleapis.com/v1/projects/demo/messages:send",
  );
  deepStrictEqual(JSON.parse(requests[1][1].body as string), message("device"));
  deepStrictEqual(Object.keys(message("device").message), [
    "token",
    "data",
    "android",
  ]);
});

test("reuses the access token until it is about to expire", async () => {
  const { requests, fetcher } = stubFetch(200, 200);
  let now = 0;
  const sender = createFcm(account, fetcher, () => now);
  const grants = () => requests.filter(([url]) => url.includes("oauth")).length;

  await sender.send("one");
  now = 3_539_000;
  await sender.send("two");
  strictEqual(grants(), 1);
  now = 3_540_000;
  await sender.send("three");
  strictEqual(grants(), 2);
});

test("tells dead tokens apart from failures", async () => {
  strictEqual(
    await createFcm(account, stubFetch(200, 404).fetcher).send("device"),
    "unregistered",
  );
  await rejects(createFcm(account, stubFetch(200, 500).fetcher).send("device"));
  const refused = stubFetch(401, 200);
  const sender = createFcm(account, refused.fetcher);
  await rejects(sender.send("device"));
  await rejects(sender.send("device"));
  strictEqual(refused.requests.length, 2);
});
