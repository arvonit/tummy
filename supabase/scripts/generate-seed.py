"""Generates supabase/seed.sql from the app's sample data, matching SampleData.swift"""

import json
import re
import uuid
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
SAMPLE = ROOT / "app/Tummy/SampleData"
PASSWORD = "tummy-local-password"


def load(name):
    text = (SAMPLE / f"{name}.json").read_text()
    # Foundation's decoder allows trailing commas, Python's doesn't
    return json.loads(re.sub(r",(\s*[\]}])", r"\1", text))


def stable_hash(string):
    """FNV-1a, as in String+StableHash.swift"""
    value = 14_695_981_039_346_656_037
    for byte in string.encode():
        value = ((value ^ byte) * 1_099_511_628_211) & 0xFFFF_FFFF_FFFF_FFFF
    return value


def stable_uuid(string):
    """UUID(stableFrom:), so seeded users have the same IDs as the app's sample users"""
    high = stable_hash(string)
    low = stable_hash("salt" + string)
    return str(uuid.UUID(bytes=high.to_bytes(8, "big") + low.to_bytes(8, "big")))


def sql(value):
    if value is None:
        return "null"
    if isinstance(value, bool):
        return "true" if value else "false"
    if isinstance(value, (int, float)):
        return repr(value)
    if isinstance(value, list):
        return "array[" + ", ".join(sql(v) for v in value) + "]::text[]" if value else "'{}'"
    return "'" + str(value).replace("'", "''") + "'"


def day(days_ago):
    """Midnight days_ago days before the seed runs, like SampleData.day"""
    return f"date_trunc('day', now()) - interval '{days_ago} days'"


users_file = load("sample_users")
rankings = load("sample_rankings")
bookmarks = load("sample_bookmarks")
ids = {u["handle"]: stable_uuid(u["handle"]) for u in users_file["users"]}

lines = [
    "-- Generated from app/Tummy/SampleData by supabase/scripts/generate-seed.py. Don't edit by hand.",
    f"-- Every sample user signs in locally as <handle>@example.test with password {PASSWORD}.",
    "",
    "-- The signup trigger creates each profile, which is then filled in",
]
for user in users_file["users"]:
    uid, handle = ids[user["handle"]], user["handle"]
    meta = json.dumps({"full_name": user["name"]})
    identity = json.dumps({"sub": uid, "email": f"{handle}@example.test"})
    lines += [
        "insert into auth.users (instance_id, id, aud, role, email, encrypted_password,",
        "  email_confirmed_at, raw_app_meta_data, raw_user_meta_data, created_at, updated_at,",
        "  confirmation_token, recovery_token, email_change_token_new, email_change)",
        f"values ('00000000-0000-0000-0000-000000000000', {sql(uid)}, 'authenticated',",
        f"  'authenticated', {sql(handle + '@example.test')},",
        f"  extensions.crypt({sql(PASSWORD)}, extensions.gen_salt('bf')), now(),",
        """  '{"provider": "email", "providers": ["email"]}', """ + sql(meta) + ", now(), now(),",
        "  '', '', '', '');",
        "insert into auth.identities (provider_id, user_id, identity_data, provider,",
        "  last_sign_in_at, created_at, updated_at)",
        f"values ({sql(uid)}, {sql(uid)}, {sql(identity)}, 'email', now(), now(), now());",
        f"update public.profiles set handle = {sql(handle)}, created_at = {sql(user['memberSince'])},",
        f"  is_private = {sql(user.get('private', False))} where id = {sql(uid)};",
        "",
    ]
lines += [
    "-- Local values for the purge cron job. They match supabase/functions/.env.example.",
    "select vault.create_secret('http://host.docker.internal:54321/functions/v1/purge', 'purge_url');",
    "select vault.create_secret('local-purge-secret', 'purge_secret');",
    "",
    f"update public.profiles set activity_seen_at = {day(users_file['activitySeenDaysAgo'])}",
    f"where id = {sql(ids[users_file['currentUser']])};",
    "",
    "-- Follows come first, so the triggers can build the inbox from rankings and bookmarks",
]
for follow in users_file["follows"]:
    accepted = follow.get("acceptedDaysAgo")
    lines += [
        "insert into public.follows (follower_id, followee_id, status, created_at, accepted_at)",
        f"values ({sql(ids[follow['follower']])}, {sql(ids[follow['followee']])},",
        f"  {sql(follow.get('status', 'accepted'))}, {day(follow['daysAgo'])},",
        f"  {day(accepted) if accepted is not None else 'null'});",
    ]

lines += ["", "-- One shared restaurant per Apple place, from its first sample entry"]
restaurants = {}
for entry in rankings:
    if entry["mapItemID"] in restaurants:
        continue
    restaurants[entry["mapItemID"]] = stable_uuid("restaurant:" + entry["mapItemID"])
    lines += [
        "insert into public.restaurants (id, apple_place_id, name, cuisine, neighborhood, latitude,",
        "  longitude)",
        f"values ({sql(restaurants[entry['mapItemID']])}, {sql(entry['mapItemID'])},",
        f"  {sql(entry['name'])}, {sql(entry['cuisine'])}, {sql(entry['neighborhood'])},",
        f"  {entry['latitude']}, {entry['longitude']});",
    ]

# Positions run in reverse of the JSON order within each list, and undated entries are spread
# over the past 6 weeks, as in SampleData.loadRankings
events = []
categories = {}
for index, entry in enumerate(rankings):
    same_list = [
        e["mapItemID"]
        for e in rankings
        if (e["user"], e["category"], e["bucket"])
        == (entry["user"], entry["category"], entry["bucket"])
    ]
    position = len(same_list) - 1 - same_list.index(entry["mapItemID"])
    ranked_days = entry.get("daysAgo", index * 11 % 42 + 3)
    updated_days = entry.get("updatedDaysAgo", ranked_days)
    categories.setdefault(entry["mapItemID"], entry["category"])
    events.append((ranked_days, [
        "insert into public.rankings (id, user_id, restaurant_id, category, bucket, position,",
        "  notes, dishes, ranked_at, updated_at)",
        f"values ({sql(stable_uuid('ranking:' + entry['user'] + entry['mapItemID']))},",
        f"  {sql(ids[entry['user']])}, {sql(restaurants[entry['mapItemID']])},",
        f"  {sql(entry['category'])}, {sql(entry['bucket'])}, {position},",
        f"  {sql(entry.get('notes', ''))}, {sql(entry.get('dishes', []))},",
        f"  {day(ranked_days)}, {day(updated_days)});",
    ]))

for entry in bookmarks:
    if entry["mapItemID"] not in restaurants:
        continue
    events.append((entry["daysAgo"], [
        "insert into public.bookmarks (id, user_id, restaurant_id, category, created_at)",
        f"values ({sql(stable_uuid('bookmark:' + entry['user'] + entry['mapItemID']))},",
        f"  {sql(ids[entry['user']])}, {sql(restaurants[entry['mapItemID']])},",
        f"  {sql(categories[entry['mapItemID']])}, {day(entry['daysAgo'])});",
    ]))

lines += ["", "-- Rankings and bookmarks oldest first, as they would have happened"]
for _, statement in sorted(events, key=lambda event: -event[0]):
    lines += statement

lines += [
    "",
    "-- Bookmarks of places a follower ranked later, which the bookmark trigger couldn't see yet",
    "insert into public.inbox_items (recipient_id, actor_id, kind, bookmark_id, created_at)",
    "select f.follower_id, b.user_id, 'bookmarked_your_place', b.id, b.created_at",
    "from public.bookmarks b",
    "join public.follows f on f.followee_id = b.user_id and f.status = 'accepted'",
    "join public.rankings r on r.user_id = f.follower_id and r.restaurant_id = b.restaurant_id",
    "on conflict do nothing;",
]

(ROOT / "supabase/seed.sql").write_text("\n".join(lines) + "\n")
print(f"{len(users_file['users'])} users, {len(rankings)} rankings, {len(bookmarks)} bookmarks")
