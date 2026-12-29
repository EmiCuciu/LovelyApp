import { createClient } from "npm:@supabase/supabase-js@2.49.8";
import { createHandler } from "./handler.ts";

const setting = (name: string) => {
  const value = Deno.env.get(name);
  if (!value) throw new Error(`${name} is not set`);
  return value;
};

const url = setting("SUPABASE_URL");
const anonKey = setting("SUPABASE_ANON_KEY");
const options = { auth: { persistSession: false, autoRefreshToken: false } };
const admin = createClient(url, setting("SUPABASE_SERVICE_ROLE_KEY"), options);

const unwrap = <T>({ data, error }: { data: T; error: Error | null }) => {
  if (error) throw error;
  return data;
};

Deno.serve(createHandler({
  async accountFor(token) {
    const { data, error } = await admin.auth.getUser(token);
    if (error && (error.status ?? 500) >= 500) throw error;
    const user = data.user;
    return user?.email ? { id: user.id, email: user.email } : null;
  },
  async checkPassword(email, password) {
    const { error } = await createClient(url, anonKey, options).auth
      .signInWithPassword({ email, password });
    if (!error) return "ok";
    if (error.status === 429) return "rate_limited";
    if (error.status === 400) return "wrong";
    throw error;
  },
  async deleteData(userId) {
    unwrap(await admin.rpc("delete_account_data", { p_user: userId }));
  },
  async objectsToRemove(userId) {
    return unwrap(
      await admin.rpc("account_deletion_objects", { p_user: userId }),
    ) as string[];
  },
  async removeObjects(names) {
    unwrap(await admin.storage.from("memories").remove(names));
  },
  async deleteUser(userId) {
    unwrap(await admin.auth.admin.deleteUser(userId));
  },
}));
