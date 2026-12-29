export type Sender = {
  send(token: string): Promise<"sent" | "unregistered">;
};

export type Claim = { day_id: string; token: string };

export type PartnerNotification = {
  userFor(token: string): Promise<string | null>;
  sender: Sender | null;
  claim(userId: string): Promise<Claim[]>;
  release(userId: string, days: string[]): Promise<void>;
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
      const { sender } = notification;
      if (!sender) return reply(200);
      const claims = await notification.claim(userId);
      const devices = [...new Set(claims.map((claim) => claim.token))];
      const results = await Promise.allSettled(
        devices.map(async (device) => {
          if (await sender.send(device) === "unregistered") {
            await notification.forgetToken(device);
          }
        }),
      );
      const failed =
        results.filter((result) => result.status === "rejected").length;
      if (!failed) return reply(200);
      if (failed === devices.length) {
        await notification.release(
          userId,
          [...new Set(claims.map((claim) => claim.day_id))],
        );
      }
      return reply(502, "unknown");
    } catch (error) {
      console.error(
        "notify-partner failed",
        error instanceof Error ? error.name : "unknown",
      );
      return reply(500, "unknown");
    }
  };
