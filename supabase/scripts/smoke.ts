// End-to-end smoke run through the public API, as the app will use it. Run it with smoke.sh.
// A and B are accounts where B follows A, and C is an account that gets deleted. Locally they are
// seeded users; against the cloud project, pass test accounts. It uploads tiny test photos, which
// the purge removes when the rankings and account are deleted.
import { createClient, type SupabaseClient } from "npm:@supabase/supabase-js@2";

const env = (name: string, fallback?: string) => {
  const value = Deno.env.get(name) ?? fallback;
  if (value === undefined) throw new Error(`${name} is not set`);
  return value;
};

const apiURL = env("API_URL");
const anonKey = env("ANON_KEY");
const password = env("SMOKE_PASSWORD", "tummy-local-password");
const accounts = {
  a: env("SMOKE_EMAIL_A", "arvonit@example.test"),
  b: env("SMOKE_EMAIL_B", "mayaeats@example.test"),
  c: env("SMOKE_EMAIL_C", "leom@example.test"),
};
// How long to wait for the purge cron job, which runs every 5 minutes
const purgeWaitSeconds = Number(env("SMOKE_PURGE_WAIT", "420"));

type Person = { id: string; db: SupabaseClient };

async function signIn(email: string): Promise<Person> {
  const db = createClient(apiURL, anonKey, { auth: { persistSession: false } });
  const { data, error } = await db.auth.signInWithPassword({ email, password });
  if (error) throw new Error(`sign in ${email}: ${error.message}`);
  return { id: data.user.id, db };
}

async function rpc<T = unknown>(who: Person, name: string, args: Record<string, unknown> = {}) {
  const { data, error } = await who.db.rpc(name, args);
  if (error) throw new Error(`${name}: ${error.message}`);
  return data as T;
}

async function uploadPhoto(who: Person, path: string) {
  const { error } = await who.db.storage.from("ranking-photos").upload(
    path,
    new Uint8Array([0xff, 0xd8, 0xff]),
    { contentType: "image/jpeg" },
  );
  return error === null;
}

type FeedRow = { kind: string; id: string; user_id: string; is_re_ranked: boolean };
const feed = (who: Person) => rpc<FeedRow[]>(who, "feed_page", { page_size: 30 });

function step(label: string, ok: boolean) {
  console.log(`${ok ? "PASS" : "FAIL"} ${label}`);
  if (!ok) Deno.exitCode = 1;
}

const a = await signIn(accounts.a);
const b = await signIn(accounts.b);
const place = {
  apple_place_id: `smoke-${crypto.randomUUID()}`,
  name: "Smoke Test Diner",
  cuisine: "Diner",
  neighborhood: "Nowhere",
  latitude: 40.7,
  longitude: -74,
  category: "restaurant",
};

// 1. Rank, re-rank, and delete, watching B's feed and inbox
await rpc(b, "rank", { ...place, bucket: "fine", at_position: 0 });
const ranking = await rpc<{ id: string }>(a, "rank", { ...place, bucket: "like", at_position: 0 });
step("A's ranking tops B's feed", (await feed(b))[0]?.id === ranking.id);
const inbox = await rpc<{ kind: string; ranking_id: string }[]>(b, "inbox_page");
step(
  "B's inbox says A ranked B's place",
  inbox.some((i) => i.kind === "ranked_your_place" && i.ranking_id === ranking.id),
);

await new Promise((resolve) => setTimeout(resolve, 1100));
await rpc(a, "rank", { ...place, bucket: "fine", at_position: 0 });
const top = (await feed(b))[0];
step("a re-rank keeps the ID and says re-ranked", top?.id === ranking.id && top.is_re_ranked);

// 2. A photo through Storage
const photoID = crypto.randomUUID();
const [{ photos_left: photosLeft }] = await rpc<{ photos_left: number }[]>(a, "upload_allowance");
step("upload_allowance leaves room for photos", photosLeft > 0);
step("A uploads a photo", await uploadPhoto(a, `${ranking.id}/${photoID}.jpg`));
step("A uploads its thumbnail", await uploadPhoto(a, `${ranking.id}/${photoID}-thumb.jpg`));
await rpc(a, "update_details", {
  ranking_id: ranking.id,
  notes: "Smoke test",
  dishes: ["Toast"],
  photos: [{ id: photoID, width: 1, height: 1 }],
});
const { data: signed } = await b.db.storage.from("ranking-photos").createSignedUrls(
  [`${ranking.id}/${photoID}.jpg`],
  3600,
);
const got = signed?.[0]?.signedUrl ? await fetch(signed[0].signedUrl) : undefined;
step("B fetches the photo with a signed URL", (await got?.arrayBuffer())?.byteLength === 3);

await rpc(a, "delete_ranking", { ranking_id: ranking.id });
step("deleting removes it from B's feed", !(await feed(b)).some((i) => i.id === ranking.id));
await rpc(b, "delete_ranking", {
  ranking_id: (await b.db.from("rankings").select("id").eq("user_id", b.id).eq(
    "restaurant_id",
    (await b.db.from("restaurants").select("id").eq("apple_place_id", place.apple_place_id)
      .single()).data!.id,
  ).single()).data!.id,
});

// 3. Block and unblock, and go private
const aRanking = await rpc<{ id: string }>(a, "rank", { ...place, bucket: "like", at_position: 0 });
await rpc(a, "block", { user_id: b.id });
step("blocking hides A from B", !(await feed(b)).some((i) => i.user_id === a.id));
await rpc(a, "unblock", { user_id: b.id });
const { name, handle } = (await rpc<{ name: string; handle: string }[]>(a, "my_profile"))[0];
await rpc(a, "update_profile", { name, handle, is_private: true, has_avatar: false });
step("B's request to private A is pending", await rpc(b, "follow", { user_id: a.id }) === "pending");
step("a private A stays hidden", !(await feed(b)).some((i) => i.user_id === a.id));
await rpc(a, "update_profile", { name, handle, is_private: false, has_avatar: false });
step("going public approves B and shows A again", (await feed(b))[0]?.id === aRanking.id);
await rpc(a, "delete_ranking", { ranking_id: aRanking.id });

// 4. Delete an account: hidden at once, purged by the cron job
const c = await signIn(accounts.c);
const cRanking = await rpc<{ id: string }>(c, "rank", { ...place, bucket: "like", at_position: 0 });
const cPhoto = crypto.randomUUID();
await uploadPhoto(c, `${cRanking.id}/${cPhoto}.jpg`);
await rpc(c, "delete_account");
const hidden = await b.db.from("profiles").select("id").eq("id", c.id);
step("a deleted account vanishes at once", hidden.data?.length === 0);

console.log(`Waiting up to ${purgeWaitSeconds}s for the purge cron job...`);
let purged = false;
for (let waited = 0; waited < purgeWaitSeconds && !purged; waited += 15) {
  await new Promise((resolve) => setTimeout(resolve, 15_000));
  const { error } = await createClient(apiURL, anonKey, { auth: { persistSession: false } })
    .auth.signInWithPassword({ email: accounts.c, password });
  purged = error !== null;
}
step("the purge deletes the auth user", purged);

// Only with the service role key, which smoke.sh passes locally
const serviceKey = Deno.env.get("SERVICE_ROLE_KEY");
if (serviceKey) {
  const admin = createClient(apiURL, serviceKey, { auth: { persistSession: false } });
  const { data } = await admin.storage.from("ranking-photos").list(cRanking.id);
  step("the purge deletes the account's photos", (data ?? []).length === 0);
}
