-- Extensions, the private schema, enums, and default privileges. Clients get nothing by default:
-- every table and function below grants exactly what it needs.
create extension if not exists pg_cron;
create extension if not exists pg_net;

create schema private;
revoke all on schema private from public;

alter default privileges in schema public revoke all on tables from anon, authenticated;
alter default privileges in schema public revoke all on sequences from anon, authenticated;
alter default privileges in schema public revoke execute on functions from anon, authenticated;
-- Postgres grants EXECUTE to PUBLIC globally, and only a global default can take that back
alter default privileges revoke execute on functions from public;

create type public.place_category as enum ('restaurant', 'bar', 'bakery', 'cafe', 'dessert');
create type public.bucket as enum ('like', 'fine', 'dislike');
create type public.follow_status as enum ('pending', 'accepted');
create type public.report_reason as enum ('spam', 'inappropriate_photos', 'harassment', 'other');
create type public.inbox_kind as enum (
  'new_follower',
  'accepted_request',
  'ranked_your_place',
  'ranked_your_bookmark',
  'bookmarked_your_place'
);
