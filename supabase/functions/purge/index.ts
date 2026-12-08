// Works the Storage purge queue. pg_cron calls it every 5 minutes with the purge secret from
// Vault. For each due job it deletes the files and folders, then for account jobs the auth user,
// which cascades every row. Failures go back on the queue with backoff.
//
// Keys and prefixes start with their bucket: ranking-photos/<ranking>/<photo>.jpg, or
// ranking-photos/<ranking>/ for a whole ranking.
import type { SupabaseClient } from "npm:@supabase/supabase-js@2";
import { handle, HTTPError, json, serviceClient } from "../_shared/http.ts";

type Job = { id: number; kind: string; keys: string[]; prefixes: string[]; user_id: string | null };

function split(key: string) {
  const slash = key.indexOf("/");
  return { bucket: key.slice(0, slash), path: key.slice(slash + 1) };
}

// Deletes paths grouped by bucket, 1000 at a time. Missing files count as deleted.
async function remove(db: SupabaseClient, keys: string[]) {
  const byBucket = Map.groupBy(keys.map(split), (key) => key.bucket);
  for (const [bucket, entries] of byBucket) {
    const paths = entries.map((entry) => entry.path);
    for (let start = 0; start < paths.length; start += 1000) {
      const { error } = await db.storage.from(bucket).remove(paths.slice(start, start + 1000));
      if (error) throw error;
    }
  }
}

// Every file directly inside the folder, as bucket/path keys
async function list(db: SupabaseClient, prefix: string): Promise<string[]> {
  const { bucket, path } = split(prefix);
  const folder = path.replace(/\/$/, "");
  const keys: string[] = [];
  for (let offset = 0;; offset += 1000) {
    const { data, error } = await db.storage.from(bucket).list(folder, { limit: 1000, offset });
    if (error) throw error;
    keys.push(...data.map((file) => `${bucket}/${folder}/${file.name}`));
    if (data.length < 1000) return keys;
  }
}

async function sameSecret(given: string, expected: string) {
  const digest = async (text: string) =>
    new Uint8Array(await crypto.subtle.digest("SHA-256", new TextEncoder().encode(text)));
  const [a, b] = await Promise.all([digest(given), digest(expected)]);
  return a.every((byte, index) => byte === b[index]);
}

Deno.serve((req) =>
  handle(req, async () => {
    const expected = Deno.env.get("PURGE_SECRET");
    const given = req.headers.get("x-purge-secret");
    if (!expected || !given || !(await sameSecret(given, expected))) {
      throw new HTTPError(401, "invalid_secret");
    }

    const db = serviceClient();
    const { data: jobs, error } = await db.rpc("purge_claim", { job_limit: 20 });
    if (error) throw error;

    let completed = 0;
    let failed = 0;
    for (const job of jobs as Job[]) {
      try {
        const listed = await Promise.all(job.prefixes.map((prefix) => list(db, prefix)));
        await remove(db, [...job.keys, ...listed.flat()]);
        if (job.kind === "account" && job.user_id) {
          const { error } = await db.auth.admin.deleteUser(job.user_id);
          if (error && error.status !== 404) throw error;
        }
        const done = await db.rpc("purge_complete", { job_id: job.id });
        if (done.error) throw done.error;
        completed++;
      } catch (error) {
        failed++;
        console.error(`purge job ${job.id} failed`, error);
        await db.rpc("purge_fail", { job_id: job.id, error: String(error) });
      }
    }
    return json({ claimed: jobs.length, completed, failed });
  })
);
