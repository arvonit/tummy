// Tests photo storage through the real Storage API, and the purge function. Run them with
// supabase/scripts/test-functions.sh, with the local stack up and the functions served.
import { assert, assertEquals } from "jsr:@std/assert@1";
import { createClient, type SupabaseClient } from "npm:@supabase/supabase-js@2";
import postgres from "npm:postgres@3";

const env = (name: string) =>
  Deno.env.get(name) ?? (() => {
    throw new Error(`${name} is not set`);
  })();

const apiURL = env("API_URL");
const anonKey = env("ANON_KEY");
const purgeSecret = "local-purge-secret";
const sql = postgres(env("DB_URL"), { max: 1 });
const admin = createClient(apiURL, env("SERVICE_ROLE_KEY"), { auth: { persistSession: false } });
const jpeg = (size = 3) => new Uint8Array(size).fill(0xff);

type Person = { id: string; db: SupabaseClient };

async function person(name: string): Promise<Person> {
  const email = `${name}-${crypto.randomUUID()}@example.test`;
  const password = crypto.randomUUID();
  const created = await admin.auth.admin.createUser({ email, password, email_confirm: true });
  if (created.error) throw created.error;
  const db = createClient(apiURL, anonKey, { auth: { persistSession: false } });
  const session = await db.auth.signInWithPassword({ email, password });
  if (session.error) throw session.error;
  return { id: created.data.user.id, db };
}

async function rpc(who: Person, name: string, args: Record<string, unknown> = {}) {
  const { data, error } = await who.db.rpc(name, args);
  if (error) throw new Error(`${name}: ${error.message}`);
  return data;
}

function rank(who: Person) {
  return rpc(who, "rank", {
    apple_place_id: crypto.randomUUID(),
    name: "Test Place",
    cuisine: "Pizza",
    neighborhood: "Here",
    latitude: 40.7,
    longitude: -74,
    category: "restaurant",
    bucket: "like",
    at_position: 0,
  });
}

const photos = (who: Person) => who.db.storage.from("ranking-photos");

function upload(who: Person, path: string, bytes = jpeg(), contentType = "image/jpeg") {
  return photos(who).upload(path, bytes, { contentType });
}

// Uploads a photo and its thumbnail for the ranking, and attaches it
async function addPhoto(who: Person, rankingID: string) {
  const photoID = crypto.randomUUID();
  for (const path of [`${rankingID}/${photoID}.jpg`, `${rankingID}/${photoID}-thumb.jpg`]) {
    const { error } = await upload(who, path);
    if (error) throw error;
  }
  await rpc(who, "update_details", {
    ranking_id: rankingID,
    notes: "",
    dishes: [],
    photos: [{ id: photoID, width: 1080, height: 1080 }],
  });
  return photoID;
}

// The paths the person gets signed URLs for
async function signable(who: Person, bucket: string, paths: string[]) {
  const { data, error } = await who.db.storage.from(bucket).createSignedUrls(paths, 3600);
  if (error) return [];
  return data.filter((item) => item.signedUrl && !item.error).map((item) => item.path);
}

async function exists(bucket: string, path: string) {
  const slash = path.lastIndexOf("/");
  const name = path.slice(slash + 1);
  const { data } = await admin.storage.from(bucket).list(slash < 0 ? "" : path.slice(0, slash), {
    search: name,
  });
  return (data ?? []).some((file) => file.name === name);
}

async function purge() {
  const response = await fetch(`${apiURL}/functions/v1/purge`, {
    method: "POST",
    headers: { "x-purge-secret": purgeSecret, "content-type": "application/json" },
    body: "{}",
  });
  assertEquals(response.status, 200, await response.clone().text());
  return await response.json();
}

const options = { sanitizeOps: false, sanitizeResources: false };

Deno.test("owners upload to their rankings and read back with signed URLs", options, async () => {
  const owner = await person("owner");
  const ranking = await rank(owner);
  const path = `${ranking.id}/${await addPhoto(owner, ranking.id)}.jpg`;

  const { data } = await photos(owner).createSignedUrls([path], 3600);
  const response = await fetch(data![0].signedUrl!);
  assertEquals((await response.arrayBuffer()).byteLength, 3);
});

Deno.test("uploads are refused outside your rankings and the bucket rules", options, async () => {
  const owner = await person("owner");
  const other = await person("other");
  const ranking = await rank(owner);
  const photoID = crypto.randomUUID();

  const refusals = [
    await upload(other, `${ranking.id}/${photoID}.jpg`),
    await upload(owner, `${ranking.id}/not-a-uuid.jpg`),
    await upload(owner, `${ranking.id}/${photoID}.jpg`, jpeg(), "image/png"),
    await upload(owner, `${ranking.id}/${photoID}.jpg`, jpeg(1024 * 1024 + 1)),
  ];
  assertEquals(refusals.map((result) => result.error !== null), [true, true, true, true]);
});

Deno.test("reads follow visibility", options, async () => {
  const owner = await person("owner");
  const viewer = await person("viewer");
  const ranking = await rank(owner);
  const path = `${ranking.id}/${await addPhoto(owner, ranking.id)}.jpg`;

  assertEquals(await signable(viewer, "ranking-photos", [path]), [path]);

  await rpc(owner, "update_profile", {
    name: "Owner",
    handle: `o${owner.id.slice(0, 8)}`,
    is_private: true,
    has_avatar: false,
  });
  assertEquals(await signable(viewer, "ranking-photos", [path]), []);

  await rpc(viewer, "follow", { user_id: owner.id });
  await rpc(owner, "approve_request", { user_id: viewer.id });
  assertEquals(await signable(viewer, "ranking-photos", [path]), [path]);

  await rpc(owner, "block", { user_id: viewer.id });
  assertEquals(await signable(viewer, "ranking-photos", [path]), []);
});

Deno.test("avatars upload, replace, and follow profile visibility", options, async () => {
  const owner = await person("owner");
  const viewer = await person("viewer");
  const avatars = owner.db.storage.from("avatars");
  const path = `${owner.id}.jpg`;
  const jpegOptions = { contentType: "image/jpeg" };

  assert((await avatars.upload(`${viewer.id}.jpg`, jpeg(), jpegOptions)).error);
  assertEquals((await avatars.upload(path, jpeg(), jpegOptions)).error, null);
  const replaced = await avatars.upload(path, jpeg(5), { ...jpegOptions, upsert: true });
  assertEquals(replaced.error, null);
  assertEquals(await signable(viewer, "avatars", [path]), [path]);

  await rpc(owner, "block", { user_id: viewer.id });
  assertEquals(await signable(viewer, "avatars", [path]), []);
});

Deno.test("the daily limit stops uploads after 30 photos", options, async () => {
  const owner = await person("owner");
  const ranking = await rank(owner);
  for (let index = 0; index < 30; index++) {
    const photoID = crypto.randomUUID();
    for (const suffix of ["", "-thumb"]) {
      const { error } = await upload(owner, `${ranking.id}/${photoID}${suffix}.jpg`);
      if (error) throw error;
    }
  }
  const [allowance] = await rpc(owner, "upload_allowance");
  assertEquals(allowance, { photos_left: 0, storage_full: false });
  assert((await upload(owner, `${ranking.id}/${crypto.randomUUID()}.jpg`)).error);
});

Deno.test("purge refuses a wrong secret", options, async () => {
  const response = await fetch(`${apiURL}/functions/v1/purge`, {
    method: "POST",
    headers: { "x-purge-secret": "wrong" },
  });
  await response.body?.cancel();
  assertEquals(response.status, 401);
});

Deno.test("deleting a photo or ranking purges its files", options, async () => {
  const owner = await person("owner");
  const ranking = await rank(owner);
  const first = await addPhoto(owner, ranking.id);

  // Attaching a second photo replaces the list, which drops the first
  const second = await addPhoto(owner, ranking.id);
  await purge();
  assertEquals(await exists("ranking-photos", `${ranking.id}/${first}.jpg`), false);
  assertEquals(await exists("ranking-photos", `${ranking.id}/${first}-thumb.jpg`), false);
  assertEquals(await exists("ranking-photos", `${ranking.id}/${second}.jpg`), true);

  await rpc(owner, "delete_ranking", { ranking_id: ranking.id });
  await purge();
  assertEquals(await exists("ranking-photos", `${ranking.id}/${second}.jpg`), false);
});

Deno.test("deleting an account hides it, then purges its files and rows", options, async () => {
  const owner = await person("owner");
  const viewer = await person("viewer");
  const ranking = await rank(owner);
  const photoID = await addPhoto(owner, ranking.id);
  await owner.db.storage.from("avatars").upload(`${owner.id}.jpg`, jpeg(), {
    contentType: "image/jpeg",
  });

  await rpc(owner, "delete_account");
  const visible = await viewer.db.from("profiles").select("id").eq("id", owner.id);
  assertEquals(visible.data, []);

  await purge();
  assertEquals(await exists("ranking-photos", `${ranking.id}/${photoID}.jpg`), false);
  assertEquals(await exists("avatars", `${owner.id}.jpg`), false);
  const [{ count }] = await sql`select count(*)::int from public.profiles where id = ${owner.id}`;
  assertEquals(count, 0);
  assert((await admin.auth.admin.getUserById(owner.id)).error, "auth user should be gone");
});

Deno.test("failed purges retry with backoff", options, async () => {
  const owner = await person("owner");
  const ranking = await rank(owner);
  const photoID = await addPhoto(owner, ranking.id);
  await rpc(owner, "delete_ranking", { ranking_id: ranking.id });
  const prefix = `ranking-photos/${ranking.id}/`;

  const docker = (action: string) =>
    new Deno.Command("docker", { args: [action, "supabase_storage_tummy"] }).output();
  await docker("stop");
  try {
    const result = await purge();
    assert(result.failed >= 1, JSON.stringify(result));
    const [job] = await sql`
      select attempts, last_error, run_after > now() as backed_off
      from private.purge_jobs where ${prefix} = any(prefixes)`;
    assertEquals(job.attempts, 1);
    assert(job.last_error);
    assert(job.backed_off);
  } finally {
    await docker("start");
  }

  // Storage takes a moment to come back
  for (let attempt = 0; attempt < 30; attempt++) {
    if ((await admin.storage.listBuckets()).error === null) break;
    await new Promise((resolve) => setTimeout(resolve, 1000));
  }
  await sql`update private.purge_jobs set run_after = now() where ${prefix} = any(prefixes)`;
  await purge();
  const [{ count }] = await sql`
    select count(*)::int from private.purge_jobs where ${prefix} = any(prefixes)`;
  assertEquals(count, 0);
  assertEquals(await exists("ranking-photos", `${ranking.id}/${photoID}.jpg`), false);
});

Deno.test({
  name: "close the database connection",
  ...options,
  fn: () => sql.end(),
});
