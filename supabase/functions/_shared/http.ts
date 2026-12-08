// Small helpers shared by the functions
import { createClient, type SupabaseClient } from "npm:@supabase/supabase-js@2";

export const json = (body: unknown, status = 200) =>
  new Response(JSON.stringify(body), { status, headers: { "content-type": "application/json" } });

export class HTTPError extends Error {
  constructor(readonly status: number, message: string) {
    super(message);
  }
}

export function serviceClient(): SupabaseClient {
  return createClient(Deno.env.get("SUPABASE_URL")!, Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!, {
    auth: { persistSession: false, autoRefreshToken: false },
  });
}

export async function handle(req: Request, handler: () => Promise<Response>) {
  if (req.method !== "POST") return json({ error: "method_not_allowed" }, 405);
  try {
    return await handler();
  } catch (error) {
    if (error instanceof HTTPError) return json({ error: error.message }, error.status);
    console.error(error);
    return json({ error: "internal" }, 500);
  }
}
