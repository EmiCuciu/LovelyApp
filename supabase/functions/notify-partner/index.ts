import { createClient } from "npm:@supabase/supabase-js@2.49.8";
import { createFcm } from "./fcm.ts";
import { type Claim, createHandler } from "./handler.ts";

const setting = (name: string) => {
  const value = Deno.env.get(name);
  if (!value) throw new Error(`${name} is not set`);
  return value;
};

const admin = createClient(
  setting("SUPABASE_URL"),
  setting("SUPABASE_SERVICE_ROLE_KEY"),
  { auth: { persistSession: false, autoRefreshToken: false } },
);

const unwrap = <T>({ data, error }: { data: T; error: Error | null }) => {
  if (error) throw error;
  return data;
};

const account = Deno.env.get("FCM_SERVICE_ACCOUNT_B64");

Deno.serve(createHandler({
  sender: account ? createFcm(account) : null,
  async userFor(token) {
    const { data, error } = await admin.auth.getUser(token);
    if (error && (error.status ?? 500) >= 500) throw error;
    return data.user?.id ?? null;
  },
  async claim(userId) {
    return unwrap(
      await admin.rpc("claim_perspective_push", { p_author: userId }),
    ) as Claim[];
  },
  async release(userId, days) {
    unwrap(
      await admin.from("perspective_announcements").delete()
        .eq("author_id", userId).in("day_id", days),
    );
  },
  async forgetToken(token) {
    unwrap(await admin.from("push_tokens").delete().eq("token", token));
  },
}));
