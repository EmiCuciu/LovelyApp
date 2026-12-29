import { deepStrictEqual, strictEqual } from "node:assert";
import { test } from "node:test";
import {
  type AccountDeletion,
  createHandler,
  removeBatchSize,
} from "./handler.ts";

const fake = (overrides: Partial<AccountDeletion> = {}) => {
  const calls: string[] = [];
  const deletion: AccountDeletion = {
    accountFor: async (token) =>
      token === "good" ? { id: "u1", email: "a@example.test" } : null,
    checkPassword: async (_email, password) =>
      password === "right" ? "ok" : "wrong",
    deleteData: async (id) => void calls.push(`data ${id}`),
    objectsToRemove: async () => ["a", "b"],
    removeObjects: async (names) => void calls.push(`remove ${names}`),
    deleteUser: async (id) => void calls.push(`user ${id}`),
    ...overrides,
  };
  return { calls, handler: createHandler(deletion) };
};

const request = (
  { method = "POST", token = "good", body = '{"password":"right"}' } = {},
) =>
  new Request("http://localhost/delete-account", {
    method,
    headers: token ? { Authorization: `Bearer ${token}` } : {},
    body: method === "POST" ? body : undefined,
  });

const answer = async (response: Response) => [
  response.status,
  (await response.json()).code,
];

test("deletes data, then files, then the account", async () => {
  const { calls, handler } = fake();
  deepStrictEqual(await answer(await handler(request())), [200, undefined]);
  deepStrictEqual(calls, ["data u1", "remove a,b", "user u1"]);
});

test("removes files in batches and skips an empty list", async () => {
  const sizes: number[] = [];
  const many = fake({
    objectsToRemove: async () => Array(removeBatchSize + 1).fill("x"),
    removeObjects: async (names) => void sizes.push(names.length),
  });
  await many.handler(request());
  deepStrictEqual(sizes, [removeBatchSize, 1]);

  const none = fake({ objectsToRemove: async () => [] });
  await none.handler(request());
  deepStrictEqual(none.calls, ["data u1", "user u1"]);
});

test("refuses requests without deleting anything", async () => {
  const cases: [Parameters<typeof request>[0], number, string][] = [
    [{ method: "GET" }, 405, "invalid_data"],
    [{ token: "" }, 401, "not_authenticated"],
    [{ token: "bad" }, 401, "not_authenticated"],
    [{ body: "not json" }, 400, "invalid_data"],
    [{ body: "null" }, 400, "invalid_data"],
    [{ body: "{}" }, 400, "invalid_data"],
    [{ body: '{"password":""}' }, 400, "invalid_data"],
    [{ body: '{"password":1}' }, 400, "invalid_data"],
    [{ body: '{"password":"wrong"}' }, 403, "invalid_credentials"],
  ];
  for (const [options, status, code] of cases) {
    const { calls, handler } = fake();
    deepStrictEqual(await answer(await handler(request(options))), [
      status,
      code,
    ]);
    deepStrictEqual(calls, []);
  }
});

test("reports the password rate limit", async () => {
  const { calls, handler } = fake({
    checkPassword: async () => "rate_limited",
  });
  deepStrictEqual(await answer(await handler(request())), [
    429,
    "over_request_rate_limit",
  ]);
  deepStrictEqual(calls, []);
});

test("keeps the account when an earlier step fails", async () => {
  for (const step of ["deleteData", "objectsToRemove", "removeObjects"]) {
    const { calls, handler } = fake({
      [step]: async () => {
        throw new Error("down");
      },
    });
    deepStrictEqual(await answer(await handler(request())), [500, "unknown"]);
    strictEqual(calls.includes("user u1"), false);
  }
});

test("answers the browser preflight", async () => {
  const { handler } = fake();
  const response = await handler(request({ method: "OPTIONS" }));
  strictEqual(response.status, 204);
  strictEqual(response.headers.get("Access-Control-Allow-Origin"), "*");
});
