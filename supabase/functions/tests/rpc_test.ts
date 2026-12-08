// RPC behavior that needs real concurrent connections, which pgTAP can't open
import { assertEquals } from "jsr:@std/assert@1";
import { createClient } from "npm:@supabase/supabase-js@2";

const apiURL = Deno.env.get("API_URL")!;
const admin = createClient(apiURL, Deno.env.get("SERVICE_ROLE_KEY")!, {
  auth: { persistSession: false },
});

Deno.test("concurrent first ranks keep positions dense", async () => {
  const email = `racer-${crypto.randomUUID()}@example.test`;
  const password = crypto.randomUUID();
  const created = await admin.auth.admin.createUser({ email, password, email_confirm: true });
  if (created.error) throw created.error;

  // One client per call, so each rank gets its own connection and transaction
  const results = await Promise.all(Array.from({ length: 10 }, async (_, index) => {
    const db = createClient(apiURL, Deno.env.get("ANON_KEY")!, {
      auth: { persistSession: false },
    });
    const session = await db.auth.signInWithPassword({ email, password });
    if (session.error) throw session.error;
    return db.rpc("rank", {
      apple_place_id: `race-${index}-${crypto.randomUUID()}`,
      name: `Race ${index}`,
      cuisine: null,
      neighborhood: "",
      latitude: 1,
      longitude: 1,
      category: "restaurant",
      bucket: "like",
      at_position: 0,
    });
  }));
  assertEquals(results.filter((r) => r.error).map((r) => r.error?.message), []);

  const { data } = await admin.from("rankings").select("position").eq(
    "user_id",
    created.data.user.id,
  )
    .order("position");
  assertEquals(data?.map((r) => r.position), [0, 1, 2, 3, 4, 5, 6, 7, 8, 9]);
});
