export type Sender = {
  send(token: string): Promise<"sent" | "unregistered">;
};

export type PartnerNotification = {
  userFor(token: string): Promise<string | null>;
  connect(): Promise<Sender | null>;
  claimTokens(userId: string): Promise<string[]>;
  forgetToken(token: string): Promise<void>;
};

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

export const createHandler =
  (notification: PartnerNotification) => async (request: Request) => {
    if (request.method === "OPTIONS") {
      return new Response(null, { status: 204, headers: corsHeaders });
    }
    if (request.method !== "POST") return reply(405, "invalid_data");
    const token = request.headers.get("Authorization")?.replace(
      /^Bearer /,
      "",
    );
    try {
      const userId = token ? await notification.userFor(token) : null;
      if (!userId) return reply(401, "not_authenticated");
      const sender = await notification.connect();
      if (!sender) return reply(200);
      const results = await Promise.allSettled(
        (await notification.claimTokens(userId)).map(async (device) => {
          if (await sender.send(device) === "unregistered") {
            await notification.forgetToken(device);
          }
        }),
      );
      return results.some((result) => result.status === "rejected")
        ? reply(502, "unknown")
        : reply(200);
    } catch (error) {
      console.error(
        "notify-partner failed",
        error instanceof Error ? error.name : "unknown",
      );
      return reply(500, "unknown");
    }
  };
