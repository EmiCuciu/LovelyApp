export type Account = { id: string; email: string };

export type PasswordCheck = "ok" | "wrong" | "rate_limited";

export type AccountDeletion = {
  accountFor(token: string): Promise<Account | null>;
  checkPassword(email: string, password: string): Promise<PasswordCheck>;
  deleteData(userId: string): Promise<void>;
  objectsToRemove(userId: string): Promise<string[]>;
  removeObjects(names: string[]): Promise<void>;
  deleteUser(userId: string): Promise<void>;
};

export const removeBatchSize = 100;

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
  "Access-Control-Allow-Headers":
    "authorization, x-client-info, apikey, content-type",
};

const reply = (status: number, code?: string) =>
  new Response(JSON.stringify(code ? { code } : {}), {
    status,
    headers: { ...corsHeaders, "Content-Type": "application/json" },
  });

const readPassword = async (request: Request) => {
  try {
    const { password } = await request.json();
    return typeof password === "string" && password ? password : null;
  } catch {
    return null;
  }
};

export const createHandler =
  (deletion: AccountDeletion) => async (request: Request) => {
    if (request.method === "OPTIONS") {
      return new Response(null, { status: 204, headers: corsHeaders });
    }
    if (request.method !== "POST") return reply(405, "invalid_data");
    try {
      const token = request.headers.get("Authorization")?.match(
        /^Bearer (.+)$/,
      )?.[1];
      const account = token ? await deletion.accountFor(token) : null;
      if (!account) return reply(401, "not_authenticated");

      const password = await readPassword(request);
      if (!password) return reply(400, "invalid_data");
      const check = await deletion.checkPassword(account.email, password);
      if (check === "rate_limited") {
        return reply(429, "over_request_rate_limit");
      }
      if (check !== "ok") return reply(403, "invalid_credentials");

      await deletion.deleteData(account.id);
      const names = await deletion.objectsToRemove(account.id);
      for (let start = 0; start < names.length; start += removeBatchSize) {
        await deletion.removeObjects(
          names.slice(start, start + removeBatchSize),
        );
      }
      await deletion.deleteUser(account.id);
      return reply(200);
    } catch (error) {
      console.error(
        "delete-account failed:",
        error instanceof Error ? error.message : "unknown",
      );
      return reply(500, "unknown");
    }
  };
