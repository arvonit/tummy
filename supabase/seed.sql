-- Generated from app/Tummy/SampleData by supabase/scripts/generate-seed.py. Don't edit by hand.
-- Every sample user signs in locally as <handle>@example.test with password tummy-local-password.

-- The signup trigger creates each profile, which is then filled in
insert into auth.users (instance_id, id, aud, role, email, encrypted_password,
  email_confirmed_at, raw_app_meta_data, raw_user_meta_data, created_at, updated_at,
  confirmation_token, recovery_token, email_change_token_new, email_change)
values ('00000000-0000-0000-0000-000000000000', '6a9d5979-1091-e6c8-0d31-462119b94d7c', 'authenticated',
  'authenticated', 'arvonit@example.test',
  extensions.crypt('tummy-local-password', extensions.gen_salt('bf')), now(),
  '{"provider": "email", "providers": ["email"]}', '{"full_name": "Arvind Kasiliya"}', now(), now(),
  '', '', '', '');
insert into auth.identities (provider_id, user_id, identity_data, provider,
  last_sign_in_at, created_at, updated_at)
values ('6a9d5979-1091-e6c8-0d31-462119b94d7c', '6a9d5979-1091-e6c8-0d31-462119b94d7c', '{"sub": "6a9d5979-1091-e6c8-0d31-462119b94d7c", "email": "arvonit@example.test"}', 'email', now(), now(), now());
update public.profiles set handle = 'arvonit', created_at = '2025-01-12T00:00:00Z',
  is_private = false where id = '6a9d5979-1091-e6c8-0d31-462119b94d7c';

insert into auth.users (instance_id, id, aud, role, email, encrypted_password,
  email_confirmed_at, raw_app_meta_data, raw_user_meta_data, created_at, updated_at,
  confirmation_token, recovery_token, email_change_token_new, email_change)
values ('00000000-0000-0000-0000-000000000000', '038f0dfc-4f16-1f22-a0bd-e3d3cf303d66', 'authenticated',
  'authenticated', 'mayaeats@example.test',
  extensions.crypt('tummy-local-password', extensions.gen_salt('bf')), now(),
  '{"provider": "email", "providers": ["email"]}', '{"full_name": "Maya Chen"}', now(), now(),
  '', '', '', '');
insert into auth.identities (provider_id, user_id, identity_data, provider,
  last_sign_in_at, created_at, updated_at)
values ('038f0dfc-4f16-1f22-a0bd-e3d3cf303d66', '038f0dfc-4f16-1f22-a0bd-e3d3cf303d66', '{"sub": "038f0dfc-4f16-1f22-a0bd-e3d3cf303d66", "email": "mayaeats@example.test"}', 'email', now(), now(), now());
update public.profiles set handle = 'mayaeats', created_at = '2024-06-03T00:00:00Z',
  is_private = false where id = '038f0dfc-4f16-1f22-a0bd-e3d3cf303d66';

insert into auth.users (instance_id, id, aud, role, email, encrypted_password,
  email_confirmed_at, raw_app_meta_data, raw_user_meta_data, created_at, updated_at,
  confirmation_token, recovery_token, email_change_token_new, email_change)
values ('00000000-0000-0000-0000-000000000000', '95a07547-4e47-f889-2942-b48960ef489d', 'authenticated',
  'authenticated', 'jbrooks@example.test',
  extensions.crypt('tummy-local-password', extensions.gen_salt('bf')), now(),
  '{"provider": "email", "providers": ["email"]}', '{"full_name": "Jordan Brooks"}', now(), now(),
  '', '', '', '');
insert into auth.identities (provider_id, user_id, identity_data, provider,
  last_sign_in_at, created_at, updated_at)
values ('95a07547-4e47-f889-2942-b48960ef489d', '95a07547-4e47-f889-2942-b48960ef489d', '{"sub": "95a07547-4e47-f889-2942-b48960ef489d", "email": "jbrooks@example.test"}', 'email', now(), now(), now());
update public.profiles set handle = 'jbrooks', created_at = '2025-03-21T00:00:00Z',
  is_private = false where id = '95a07547-4e47-f889-2942-b48960ef489d';

insert into auth.users (instance_id, id, aud, role, email, encrypted_password,
  email_confirmed_at, raw_app_meta_data, raw_user_meta_data, created_at, updated_at,
  confirmation_token, recovery_token, email_change_token_new, email_change)
values ('00000000-0000-0000-0000-000000000000', 'e8ffd51b-027d-523e-d20e-c4836fbc73fa', 'authenticated',
  'authenticated', 'priyar@example.test',
  extensions.crypt('tummy-local-password', extensions.gen_salt('bf')), now(),
  '{"provider": "email", "providers": ["email"]}', '{"full_name": "Priya Raman"}', now(), now(),
  '', '', '', '');
insert into auth.identities (provider_id, user_id, identity_data, provider,
  last_sign_in_at, created_at, updated_at)
values ('e8ffd51b-027d-523e-d20e-c4836fbc73fa', 'e8ffd51b-027d-523e-d20e-c4836fbc73fa', '{"sub": "e8ffd51b-027d-523e-d20e-c4836fbc73fa", "email": "priyar@example.test"}', 'email', now(), now(), now());
update public.profiles set handle = 'priyar', created_at = '2024-11-09T00:00:00Z',
  is_private = false where id = 'e8ffd51b-027d-523e-d20e-c4836fbc73fa';

insert into auth.users (instance_id, id, aud, role, email, encrypted_password,
  email_confirmed_at, raw_app_meta_data, raw_user_meta_data, created_at, updated_at,
  confirmation_token, recovery_token, email_change_token_new, email_change)
values ('00000000-0000-0000-0000-000000000000', '24988dad-a1ef-bc16-c249-960a168608c2', 'authenticated',
  'authenticated', 'leom@example.test',
  extensions.crypt('tummy-local-password', extensions.gen_salt('bf')), now(),
  '{"provider": "email", "providers": ["email"]}', '{"full_name": "Leo Martins"}', now(), now(),
  '', '', '', '');
insert into auth.identities (provider_id, user_id, identity_data, provider,
  last_sign_in_at, created_at, updated_at)
values ('24988dad-a1ef-bc16-c249-960a168608c2', '24988dad-a1ef-bc16-c249-960a168608c2', '{"sub": "24988dad-a1ef-bc16-c249-960a168608c2", "email": "leom@example.test"}', 'email', now(), now(), now());
update public.profiles set handle = 'leom', created_at = '2025-07-30T00:00:00Z',
  is_private = true where id = '24988dad-a1ef-bc16-c249-960a168608c2';

insert into auth.users (instance_id, id, aud, role, email, encrypted_password,
  email_confirmed_at, raw_app_meta_data, raw_user_meta_data, created_at, updated_at,
  confirmation_token, recovery_token, email_change_token_new, email_change)
values ('00000000-0000-0000-0000-000000000000', '99e2cb9f-7a40-8404-da2f-6004fbfa34f0', 'authenticated',
  'authenticated', 'sofiaa@example.test',
  extensions.crypt('tummy-local-password', extensions.gen_salt('bf')), now(),
  '{"provider": "email", "providers": ["email"]}', '{"full_name": "Sofia Alvarez"}', now(), now(),
  '', '', '', '');
insert into auth.identities (provider_id, user_id, identity_data, provider,
  last_sign_in_at, created_at, updated_at)
values ('99e2cb9f-7a40-8404-da2f-6004fbfa34f0', '99e2cb9f-7a40-8404-da2f-6004fbfa34f0', '{"sub": "99e2cb9f-7a40-8404-da2f-6004fbfa34f0", "email": "sofiaa@example.test"}', 'email', now(), now(), now());
update public.profiles set handle = 'sofiaa', created_at = '2024-02-14T00:00:00Z',
  is_private = false where id = '99e2cb9f-7a40-8404-da2f-6004fbfa34f0';

insert into auth.users (instance_id, id, aud, role, email, encrypted_password,
  email_confirmed_at, raw_app_meta_data, raw_user_meta_data, created_at, updated_at,
  confirmation_token, recovery_token, email_change_token_new, email_change)
values ('00000000-0000-0000-0000-000000000000', '227a5c61-fc34-f610-62c8-00393bad1754', 'authenticated',
  'authenticated', 'samokafor@example.test',
  extensions.crypt('tummy-local-password', extensions.gen_salt('bf')), now(),
  '{"provider": "email", "providers": ["email"]}', '{"full_name": "Sam Okafor"}', now(), now(),
  '', '', '', '');
insert into auth.identities (provider_id, user_id, identity_data, provider,
  last_sign_in_at, created_at, updated_at)
values ('227a5c61-fc34-f610-62c8-00393bad1754', '227a5c61-fc34-f610-62c8-00393bad1754', '{"sub": "227a5c61-fc34-f610-62c8-00393bad1754", "email": "samokafor@example.test"}', 'email', now(), now(), now());
update public.profiles set handle = 'samokafor', created_at = '2025-09-05T00:00:00Z',
  is_private = false where id = '227a5c61-fc34-f610-62c8-00393bad1754';

insert into auth.users (instance_id, id, aud, role, email, encrypted_password,
  email_confirmed_at, raw_app_meta_data, raw_user_meta_data, created_at, updated_at,
  confirmation_token, recovery_token, email_change_token_new, email_change)
values ('00000000-0000-0000-0000-000000000000', '0e3d7171-9d52-c351-777a-925d9d0738a5', 'authenticated',
  'authenticated', 'norap@example.test',
  extensions.crypt('tummy-local-password', extensions.gen_salt('bf')), now(),
  '{"provider": "email", "providers": ["email"]}', '{"full_name": "Nora Patel"}', now(), now(),
  '', '', '', '');
insert into auth.identities (provider_id, user_id, identity_data, provider,
  last_sign_in_at, created_at, updated_at)
values ('0e3d7171-9d52-c351-777a-925d9d0738a5', '0e3d7171-9d52-c351-777a-925d9d0738a5', '{"sub": "0e3d7171-9d52-c351-777a-925d9d0738a5", "email": "norap@example.test"}', 'email', now(), now(), now());
update public.profiles set handle = 'norap', created_at = '2025-05-18T00:00:00Z',
  is_private = true where id = '0e3d7171-9d52-c351-777a-925d9d0738a5';

insert into auth.users (instance_id, id, aud, role, email, encrypted_password,
  email_confirmed_at, raw_app_meta_data, raw_user_meta_data, created_at, updated_at,
  confirmation_token, recovery_token, email_change_token_new, email_change)
values ('00000000-0000-0000-0000-000000000000', '4dbed3f4-5338-2290-a113-d8648993eed4', 'authenticated',
  'authenticated', 'theokim@example.test',
  extensions.crypt('tummy-local-password', extensions.gen_salt('bf')), now(),
  '{"provider": "email", "providers": ["email"]}', '{"full_name": "Theo Kim"}', now(), now(),
  '', '', '', '');
insert into auth.identities (provider_id, user_id, identity_data, provider,
  last_sign_in_at, created_at, updated_at)
values ('4dbed3f4-5338-2290-a113-d8648993eed4', '4dbed3f4-5338-2290-a113-d8648993eed4', '{"sub": "4dbed3f4-5338-2290-a113-d8648993eed4", "email": "theokim@example.test"}', 'email', now(), now(), now());
update public.profiles set handle = 'theokim', created_at = '2026-02-02T00:00:00Z',
  is_private = false where id = '4dbed3f4-5338-2290-a113-d8648993eed4';

insert into auth.users (instance_id, id, aud, role, email, encrypted_password,
  email_confirmed_at, raw_app_meta_data, raw_user_meta_data, created_at, updated_at,
  confirmation_token, recovery_token, email_change_token_new, email_change)
values ('00000000-0000-0000-0000-000000000000', '8182da83-a8d1-fa17-5736-e288b0002393', 'authenticated',
  'authenticated', 'avarossi@example.test',
  extensions.crypt('tummy-local-password', extensions.gen_salt('bf')), now(),
  '{"provider": "email", "providers": ["email"]}', '{"full_name": "Ava Rossi"}', now(), now(),
  '', '', '', '');
insert into auth.identities (provider_id, user_id, identity_data, provider,
  last_sign_in_at, created_at, updated_at)
values ('8182da83-a8d1-fa17-5736-e288b0002393', '8182da83-a8d1-fa17-5736-e288b0002393', '{"sub": "8182da83-a8d1-fa17-5736-e288b0002393", "email": "avarossi@example.test"}', 'email', now(), now(), now());
update public.profiles set handle = 'avarossi', created_at = '2026-08-27T00:00:00Z',
  is_private = false where id = '8182da83-a8d1-fa17-5736-e288b0002393';

insert into auth.users (instance_id, id, aud, role, email, encrypted_password,
  email_confirmed_at, raw_app_meta_data, raw_user_meta_data, created_at, updated_at,
  confirmation_token, recovery_token, email_change_token_new, email_change)
values ('00000000-0000-0000-0000-000000000000', '348193af-65ae-432b-68e4-c1b689b9e01f', 'authenticated',
  'authenticated', 'miatorres@example.test',
  extensions.crypt('tummy-local-password', extensions.gen_salt('bf')), now(),
  '{"provider": "email", "providers": ["email"]}', '{"full_name": "Mia Torres"}', now(), now(),
  '', '', '', '');
insert into auth.identities (provider_id, user_id, identity_data, provider,
  last_sign_in_at, created_at, updated_at)
values ('348193af-65ae-432b-68e4-c1b689b9e01f', '348193af-65ae-432b-68e4-c1b689b9e01f', '{"sub": "348193af-65ae-432b-68e4-c1b689b9e01f", "email": "miatorres@example.test"}', 'email', now(), now(), now());
update public.profiles set handle = 'miatorres', created_at = '2026-04-11T00:00:00Z',
  is_private = false where id = '348193af-65ae-432b-68e4-c1b689b9e01f';

insert into auth.users (instance_id, id, aud, role, email, encrypted_password,
  email_confirmed_at, raw_app_meta_data, raw_user_meta_data, created_at, updated_at,
  confirmation_token, recovery_token, email_change_token_new, email_change)
values ('00000000-0000-0000-0000-000000000000', 'af6b905d-ee2d-fbe7-4fc2-d1d66ae7acbb', 'authenticated',
  'authenticated', 'bencarter@example.test',
  extensions.crypt('tummy-local-password', extensions.gen_salt('bf')), now(),
  '{"provider": "email", "providers": ["email"]}', '{"full_name": "Ben Carter"}', now(), now(),
  '', '', '', '');
insert into auth.identities (provider_id, user_id, identity_data, provider,
  last_sign_in_at, created_at, updated_at)
values ('af6b905d-ee2d-fbe7-4fc2-d1d66ae7acbb', 'af6b905d-ee2d-fbe7-4fc2-d1d66ae7acbb', '{"sub": "af6b905d-ee2d-fbe7-4fc2-d1d66ae7acbb", "email": "bencarter@example.test"}', 'email', now(), now(), now());
update public.profiles set handle = 'bencarter', created_at = '2025-10-02T00:00:00Z',
  is_private = false where id = 'af6b905d-ee2d-fbe7-4fc2-d1d66ae7acbb';

insert into auth.users (instance_id, id, aud, role, email, encrypted_password,
  email_confirmed_at, raw_app_meta_data, raw_user_meta_data, created_at, updated_at,
  confirmation_token, recovery_token, email_change_token_new, email_change)
values ('00000000-0000-0000-0000-000000000000', '94d34bd9-4399-aac3-5949-4904f5f65a9f', 'authenticated',
  'authenticated', 'graceliu@example.test',
  extensions.crypt('tummy-local-password', extensions.gen_salt('bf')), now(),
  '{"provider": "email", "providers": ["email"]}', '{"full_name": "Grace Liu"}', now(), now(),
  '', '', '', '');
insert into auth.identities (provider_id, user_id, identity_data, provider,
  last_sign_in_at, created_at, updated_at)
values ('94d34bd9-4399-aac3-5949-4904f5f65a9f', '94d34bd9-4399-aac3-5949-4904f5f65a9f', '{"sub": "94d34bd9-4399-aac3-5949-4904f5f65a9f", "email": "graceliu@example.test"}', 'email', now(), now(), now());
update public.profiles set handle = 'graceliu', created_at = '2025-12-19T00:00:00Z',
  is_private = false where id = '94d34bd9-4399-aac3-5949-4904f5f65a9f';

insert into auth.users (instance_id, id, aud, role, email, encrypted_password,
  email_confirmed_at, raw_app_meta_data, raw_user_meta_data, created_at, updated_at,
  confirmation_token, recovery_token, email_change_token_new, email_change)
values ('00000000-0000-0000-0000-000000000000', '1754070a-2655-23e3-a157-802441a3a6b7', 'authenticated',
  'authenticated', 'lenaf@example.test',
  extensions.crypt('tummy-local-password', extensions.gen_salt('bf')), now(),
  '{"provider": "email", "providers": ["email"]}', '{"full_name": "Lena Fischer"}', now(), now(),
  '', '', '', '');
insert into auth.identities (provider_id, user_id, identity_data, provider,
  last_sign_in_at, created_at, updated_at)
values ('1754070a-2655-23e3-a157-802441a3a6b7', '1754070a-2655-23e3-a157-802441a3a6b7', '{"sub": "1754070a-2655-23e3-a157-802441a3a6b7", "email": "lenaf@example.test"}', 'email', now(), now(), now());
update public.profiles set handle = 'lenaf', created_at = '2026-01-25T00:00:00Z',
  is_private = false where id = '1754070a-2655-23e3-a157-802441a3a6b7';

insert into auth.users (instance_id, id, aud, role, email, encrypted_password,
  email_confirmed_at, raw_app_meta_data, raw_user_meta_data, created_at, updated_at,
  confirmation_token, recovery_token, email_change_token_new, email_change)
values ('00000000-0000-0000-0000-000000000000', '10b52aae-265a-64a2-abaa-4233073ffbf6', 'authenticated',
  'authenticated', 'omarh@example.test',
  extensions.crypt('tummy-local-password', extensions.gen_salt('bf')), now(),
  '{"provider": "email", "providers": ["email"]}', '{"full_name": "Omar Haddad"}', now(), now(),
  '', '', '', '');
insert into auth.identities (provider_id, user_id, identity_data, provider,
  last_sign_in_at, created_at, updated_at)
values ('10b52aae-265a-64a2-abaa-4233073ffbf6', '10b52aae-265a-64a2-abaa-4233073ffbf6', '{"sub": "10b52aae-265a-64a2-abaa-4233073ffbf6", "email": "omarh@example.test"}', 'email', now(), now(), now());
update public.profiles set handle = 'omarh', created_at = '2026-06-08T00:00:00Z',
  is_private = false where id = '10b52aae-265a-64a2-abaa-4233073ffbf6';

-- Local values for the purge cron job. They match supabase/functions/.env.example.
select vault.create_secret('http://host.docker.internal:54321/functions/v1/purge', 'purge_url');
select vault.create_secret('local-purge-secret', 'purge_secret');

update public.profiles set activity_seen_at = date_trunc('day', now()) - interval '2 days'
where id = '6a9d5979-1091-e6c8-0d31-462119b94d7c';

-- Follows come first, so the triggers can build the inbox from rankings and bookmarks
insert into public.follows (follower_id, followee_id, status, created_at, accepted_at)
values ('6a9d5979-1091-e6c8-0d31-462119b94d7c', '038f0dfc-4f16-1f22-a0bd-e3d3cf303d66',
  'accepted', date_trunc('day', now()) - interval '300 days',
  null);
insert into public.follows (follower_id, followee_id, status, created_at, accepted_at)
values ('6a9d5979-1091-e6c8-0d31-462119b94d7c', '95a07547-4e47-f889-2942-b48960ef489d',
  'accepted', date_trunc('day', now()) - interval '250 days',
  null);
insert into public.follows (follower_id, followee_id, status, created_at, accepted_at)
values ('6a9d5979-1091-e6c8-0d31-462119b94d7c', 'e8ffd51b-027d-523e-d20e-c4836fbc73fa',
  'accepted', date_trunc('day', now()) - interval '200 days',
  null);
insert into public.follows (follower_id, followee_id, status, created_at, accepted_at)
values ('6a9d5979-1091-e6c8-0d31-462119b94d7c', '24988dad-a1ef-bc16-c249-960a168608c2',
  'accepted', date_trunc('day', now()) - interval '9 days',
  date_trunc('day', now()) - interval '1 days');
insert into public.follows (follower_id, followee_id, status, created_at, accepted_at)
values ('6a9d5979-1091-e6c8-0d31-462119b94d7c', '99e2cb9f-7a40-8404-da2f-6004fbfa34f0',
  'accepted', date_trunc('day', now()) - interval '150 days',
  null);
insert into public.follows (follower_id, followee_id, status, created_at, accepted_at)
values ('6a9d5979-1091-e6c8-0d31-462119b94d7c', '227a5c61-fc34-f610-62c8-00393bad1754',
  'accepted', date_trunc('day', now()) - interval '60 days',
  null);
insert into public.follows (follower_id, followee_id, status, created_at, accepted_at)
values ('038f0dfc-4f16-1f22-a0bd-e3d3cf303d66', '6a9d5979-1091-e6c8-0d31-462119b94d7c',
  'accepted', date_trunc('day', now()) - interval '299 days',
  null);
insert into public.follows (follower_id, followee_id, status, created_at, accepted_at)
values ('95a07547-4e47-f889-2942-b48960ef489d', '6a9d5979-1091-e6c8-0d31-462119b94d7c',
  'accepted', date_trunc('day', now()) - interval '240 days',
  null);
insert into public.follows (follower_id, followee_id, status, created_at, accepted_at)
values ('e8ffd51b-027d-523e-d20e-c4836fbc73fa', '6a9d5979-1091-e6c8-0d31-462119b94d7c',
  'accepted', date_trunc('day', now()) - interval '5 days',
  null);
insert into public.follows (follower_id, followee_id, status, created_at, accepted_at)
values ('99e2cb9f-7a40-8404-da2f-6004fbfa34f0', '6a9d5979-1091-e6c8-0d31-462119b94d7c',
  'accepted', date_trunc('day', now()) - interval '1 days',
  null);
insert into public.follows (follower_id, followee_id, status, created_at, accepted_at)
values ('4dbed3f4-5338-2290-a113-d8648993eed4', '6a9d5979-1091-e6c8-0d31-462119b94d7c',
  'pending', date_trunc('day', now()) - interval '1 days',
  null);
insert into public.follows (follower_id, followee_id, status, created_at, accepted_at)
values ('8182da83-a8d1-fa17-5736-e288b0002393', '6a9d5979-1091-e6c8-0d31-462119b94d7c',
  'pending', date_trunc('day', now()) - interval '3 days',
  null);
insert into public.follows (follower_id, followee_id, status, created_at, accepted_at)
values ('038f0dfc-4f16-1f22-a0bd-e3d3cf303d66', 'e8ffd51b-027d-523e-d20e-c4836fbc73fa',
  'accepted', date_trunc('day', now()) - interval '100 days',
  null);
insert into public.follows (follower_id, followee_id, status, created_at, accepted_at)
values ('e8ffd51b-027d-523e-d20e-c4836fbc73fa', '038f0dfc-4f16-1f22-a0bd-e3d3cf303d66',
  'accepted', date_trunc('day', now()) - interval '100 days',
  null);
insert into public.follows (follower_id, followee_id, status, created_at, accepted_at)
values ('24988dad-a1ef-bc16-c249-960a168608c2', '95a07547-4e47-f889-2942-b48960ef489d',
  'accepted', date_trunc('day', now()) - interval '80 days',
  null);
insert into public.follows (follower_id, followee_id, status, created_at, accepted_at)
values ('99e2cb9f-7a40-8404-da2f-6004fbfa34f0', '038f0dfc-4f16-1f22-a0bd-e3d3cf303d66',
  'accepted', date_trunc('day', now()) - interval '70 days',
  null);
insert into public.follows (follower_id, followee_id, status, created_at, accepted_at)
values ('0e3d7171-9d52-c351-777a-925d9d0738a5', '038f0dfc-4f16-1f22-a0bd-e3d3cf303d66',
  'accepted', date_trunc('day', now()) - interval '40 days',
  null);
insert into public.follows (follower_id, followee_id, status, created_at, accepted_at)
values ('038f0dfc-4f16-1f22-a0bd-e3d3cf303d66', '0e3d7171-9d52-c351-777a-925d9d0738a5',
  'accepted', date_trunc('day', now()) - interval '40 days',
  null);
insert into public.follows (follower_id, followee_id, status, created_at, accepted_at)
values ('348193af-65ae-432b-68e4-c1b689b9e01f', '6a9d5979-1091-e6c8-0d31-462119b94d7c',
  'accepted', date_trunc('day', now()) - interval '20 days',
  null);
insert into public.follows (follower_id, followee_id, status, created_at, accepted_at)
values ('038f0dfc-4f16-1f22-a0bd-e3d3cf303d66', 'af6b905d-ee2d-fbe7-4fc2-d1d66ae7acbb',
  'accepted', date_trunc('day', now()) - interval '90 days',
  null);
insert into public.follows (follower_id, followee_id, status, created_at, accepted_at)
values ('95a07547-4e47-f889-2942-b48960ef489d', 'af6b905d-ee2d-fbe7-4fc2-d1d66ae7acbb',
  'accepted', date_trunc('day', now()) - interval '85 days',
  null);
insert into public.follows (follower_id, followee_id, status, created_at, accepted_at)
values ('99e2cb9f-7a40-8404-da2f-6004fbfa34f0', 'af6b905d-ee2d-fbe7-4fc2-d1d66ae7acbb',
  'accepted', date_trunc('day', now()) - interval '60 days',
  null);
insert into public.follows (follower_id, followee_id, status, created_at, accepted_at)
values ('038f0dfc-4f16-1f22-a0bd-e3d3cf303d66', '94d34bd9-4399-aac3-5949-4904f5f65a9f',
  'accepted', date_trunc('day', now()) - interval '50 days',
  null);
insert into public.follows (follower_id, followee_id, status, created_at, accepted_at)
values ('99e2cb9f-7a40-8404-da2f-6004fbfa34f0', '94d34bd9-4399-aac3-5949-4904f5f65a9f',
  'accepted', date_trunc('day', now()) - interval '45 days',
  null);
insert into public.follows (follower_id, followee_id, status, created_at, accepted_at)
values ('e8ffd51b-027d-523e-d20e-c4836fbc73fa', '1754070a-2655-23e3-a157-802441a3a6b7',
  'accepted', date_trunc('day', now()) - interval '30 days',
  null);
insert into public.follows (follower_id, followee_id, status, created_at, accepted_at)
values ('227a5c61-fc34-f610-62c8-00393bad1754', '10b52aae-265a-64a2-abaa-4233073ffbf6',
  'accepted', date_trunc('day', now()) - interval '25 days',
  null);

-- One shared restaurant per Apple place, from its first sample entry
insert into public.restaurants (id, apple_place_id, name, cuisine, neighborhood, latitude,
  longitude)
values ('b3bac462-a7fc-2b5b-8e5d-82dec8b86557', 'I489A4573AE22CBCA',
  'Lucali', 'Pizza', 'Carroll Gardens',
  40.6818474, -74.0003963);
insert into public.restaurants (id, apple_place_id, name, cuisine, neighborhood, latitude,
  longitude)
values ('fee53720-7a2b-61c8-3201-f8b10115ffac', 'I831DEBCEE03AFD01',
  'Via Carota', 'Italian', 'West Village',
  40.7331022, -74.0036526);
insert into public.restaurants (id, apple_place_id, name, cuisine, neighborhood, latitude,
  longitude)
values ('473d2592-d1db-c96f-50ad-30c66dbd7deb', 'IBB4C75E7EBE40E08',
  'Katz''s Delicatessen', 'Deli', 'Lower East Side',
  40.7223633, -73.9873614);
insert into public.restaurants (id, apple_place_id, name, cuisine, neighborhood, latitude,
  longitude)
values ('8c3b112c-b8bf-ed84-f03a-800ce7109d90', 'I18C0B9513FC3E18A',
  'Dhamaka', 'Indian', 'Lower East Side',
  40.7182402, -73.987999);
insert into public.restaurants (id, apple_place_id, name, cuisine, neighborhood, latitude,
  longitude)
values ('6a5d481c-8eb6-466c-8673-f94eee48e698', 'I8BC4C9925DC7DF17',
  'Thai Diner', 'Thai', 'Nolita',
  40.7207475, -73.9956781);
insert into public.restaurants (id, apple_place_id, name, cuisine, neighborhood, latitude,
  longitude)
values ('cf6e2a7a-0b77-4b8c-5c27-2946e8a34a68', 'I7510719EB3804FC6',
  'Cervo''s', 'Seafood', 'Lower East Side',
  40.7148502, -73.9913717);
insert into public.restaurants (id, apple_place_id, name, cuisine, neighborhood, latitude,
  longitude)
values ('f348aba3-cf16-f55d-7125-675dafad11c1', 'IA4CF990F93D3B8F5',
  'Raku', 'Japanese', 'East Village',
  40.7265058, -73.9866909);
insert into public.restaurants (id, apple_place_id, name, cuisine, neighborhood, latitude,
  longitude)
values ('9e86ca82-ab0c-ccf4-738a-dfcf2235cad8', 'IC01BB4A486A16A6E',
  'Russ & Daughters', 'Jewish', 'Lower East Side',
  40.7196152, -73.9895648);
insert into public.restaurants (id, apple_place_id, name, cuisine, neighborhood, latitude,
  longitude)
values ('741bfee9-378a-02f9-86d2-2f94fde2eb5d', 'IF34F9A0D388083E',
  'Joe''s Pizza', 'Pizza', 'Greenwich Village',
  40.7305434, -74.0020708);
insert into public.restaurants (id, apple_place_id, name, cuisine, neighborhood, latitude,
  longitude)
values ('28f9aa82-d7b6-414d-1345-07797419ed69', 'I93BF259C4BFD7134',
  'Los Tacos No. 1', 'Mexican', 'Chelsea',
  40.742206, -74.0059762);
insert into public.restaurants (id, apple_place_id, name, cuisine, neighborhood, latitude,
  longitude)
values ('790e6572-03fc-fa3e-a591-cbc5dfd90932', 'I5DA6B403F7D21EC0',
  'Superiority Burger', 'Vegetarian', 'East Village',
  40.72648, -73.9835);
insert into public.restaurants (id, apple_place_id, name, cuisine, neighborhood, latitude,
  longitude)
values ('31027b53-8dfa-dcbf-5ed1-d9c0e7e16e1b', 'IB8413D9DB465BF7E',
  'Prince St. Pizza', 'Pizza', 'Nolita',
  40.7229755, -73.9945689);
insert into public.restaurants (id, apple_place_id, name, cuisine, neighborhood, latitude,
  longitude)
values ('3fdd7f34-b122-48e9-8e15-e541abcd84b5', 'IBD1D45FEC4FF71FB',
  'Nan Xiang Soup Dumplings', 'Chinese', 'East Village',
  40.7292496, -73.9889295);
insert into public.restaurants (id, apple_place_id, name, cuisine, neighborhood, latitude,
  longitude)
values ('af6251ec-0ccf-7656-1d40-21607e188092', 'I3F1C7C5D6D13B539',
  'Balthazar', 'French', 'SoHo',
  40.7226925, -73.9982465);
insert into public.restaurants (id, apple_place_id, name, cuisine, neighborhood, latitude,
  longitude)
values ('92138850-409e-e0a7-3ef8-b9f93f34da43', 'I5002A25A0C8563A',
  'Veselka', 'Ukrainian', 'East Village',
  40.7290024, -73.9870004);
insert into public.restaurants (id, apple_place_id, name, cuisine, neighborhood, latitude,
  longitude)
values ('6a1d96ea-044b-4070-0c0e-ed88590666cc', 'I11DF8AEF6E79E0E2',
  'Joe''s Shanghai', 'Chinese', 'Chinatown',
  40.7156676, -73.9966965);
insert into public.restaurants (id, apple_place_id, name, cuisine, neighborhood, latitude,
  longitude)
values ('5a2e8ffe-c25b-ece6-5f0d-cff24e2c9782', 'IDC13E83D5392FB65',
  'Mamoun''s Falafel', 'Middle Eastern', 'Greenwich Village',
  40.7302075, -74.0004254);
insert into public.restaurants (id, apple_place_id, name, cuisine, neighborhood, latitude,
  longitude)
values ('49c59c0d-4a1e-10cf-77c9-a270e94f2983', 'I7E678AB4EAC30778',
  'Shake Shack', 'Burgers', 'Flatiron',
  40.7415285, -73.9882058);
insert into public.restaurants (id, apple_place_id, name, cuisine, neighborhood, latitude,
  longitude)
values ('b187af24-6b52-2dcd-8ece-6e2979e406e1', 'I357B244BD8E3AA65',
  'Westville East', 'American', 'East Village',
  40.7284067, -73.9819775);
insert into public.restaurants (id, apple_place_id, name, cuisine, neighborhood, latitude,
  longitude)
values ('281212ae-d94b-9137-c75a-f491735f8bc3', 'I69E874DDD32075B2',
  'Hard Rock Cafe', 'American', 'Times Square',
  40.756969, -73.9865488);
insert into public.restaurants (id, apple_place_id, name, cuisine, neighborhood, latitude,
  longitude)
values ('bc610266-77ad-2dc1-d2af-fcbee8242dfd', 'I41430B94D5AEAB4C',
  'Bubba Gump Shrimp Co.', 'Seafood', 'Times Square',
  40.7572635, -73.9864494);
insert into public.restaurants (id, apple_place_id, name, cuisine, neighborhood, latitude,
  longitude)
values ('99dc4cff-82ed-7fbd-71d0-aac3422202e1', 'I74DC5CC065EA36D7',
  'Olive Garden', 'Italian', 'Times Square',
  40.7594248, -73.984688);
insert into public.restaurants (id, apple_place_id, name, cuisine, neighborhood, latitude,
  longitude)
values ('0341c181-4600-d930-47f7-69c9b603dc24', 'IB0F4FD6C46C5961F',
  'TGI Fridays', 'American', 'Times Square',
  40.7582447, -73.9840384);
insert into public.restaurants (id, apple_place_id, name, cuisine, neighborhood, latitude,
  longitude)
values ('549022ca-c0e1-65e7-8a55-014fcdacd123', 'I36266C8FB7462CAA',
  'Attaboy', 'Cocktails', 'Lower East Side',
  40.7188904, -73.9913745);
insert into public.restaurants (id, apple_place_id, name, cuisine, neighborhood, latitude,
  longitude)
values ('aba0a57d-b9cd-ba62-4134-a7d762d6631e', 'IC3C9F61E33B4E83A',
  'Please Don''t Tell', 'Cocktails', 'East Village',
  40.7271124, -73.983779);
insert into public.restaurants (id, apple_place_id, name, cuisine, neighborhood, latitude,
  longitude)
values ('292df29c-c9bb-314f-02ff-3bb5f48a667b', 'I1E2CABDB355FA239',
  'Death & Co', 'Cocktails', 'East Village',
  40.7258867, -73.984719);
insert into public.restaurants (id, apple_place_id, name, cuisine, neighborhood, latitude,
  longitude)
values ('74877b9c-8960-1714-f16a-b199d2f93f68', 'I8210BBA13915CD56',
  'Employees Only', 'Cocktails', 'West Village',
  40.7334577, -74.006156);
insert into public.restaurants (id, apple_place_id, name, cuisine, neighborhood, latitude,
  longitude)
values ('f1ce75cd-d1d5-eaf6-dc79-d0d67d30202a', 'IEA8602A26C7B4A3F',
  'McSorley''s Old Ale House', 'Beer', 'East Village',
  40.7287511, -73.9897108);
insert into public.restaurants (id, apple_place_id, name, cuisine, neighborhood, latitude,
  longitude)
values ('1d26a064-34d1-afb8-09d6-e5d7b3f4751c', 'IBC82EF82722587E9',
  'Breads Bakery', 'Babka', 'Union Square',
  40.7368359, -73.9916583);
insert into public.restaurants (id, apple_place_id, name, cuisine, neighborhood, latitude,
  longitude)
values ('72259de4-8b11-a5aa-98a2-4eb242ef7856', 'I88F8E0C05B17E14D',
  'Supermoon Bakehouse', 'Pastries', 'Lower East Side',
  40.719822, -73.9872484);
insert into public.restaurants (id, apple_place_id, name, cuisine, neighborhood, latitude,
  longitude)
values ('5ddd17cb-f639-2e61-aef1-98f4d1bb8b85', 'ID44EC13430EE2EB0',
  'Levain Bakery', 'Cookies', 'Upper West Side',
  40.7815345, -73.979294);
insert into public.restaurants (id, apple_place_id, name, cuisine, neighborhood, latitude,
  longitude)
values ('946d725d-50d5-83fe-ce0f-13b9369b9b32', 'I4275B6CF2B66BF8B',
  'Dominique Ansel Bakery', 'Pastries', 'SoHo',
  40.7251533, -74.0029677);
insert into public.restaurants (id, apple_place_id, name, cuisine, neighborhood, latitude,
  longitude)
values ('112b3320-6258-1141-659f-9882ceaaf68d', 'I45DF14DB29C44792',
  'La Cabra', 'Coffee', 'SoHo',
  40.7242923, -73.9961915);
insert into public.restaurants (id, apple_place_id, name, cuisine, neighborhood, latitude,
  longitude)
values ('6d262b80-a3ae-338a-8e8e-29c77ef2194e', 'I4BACB91A8821A963',
  'Abraço', 'Coffee', 'East Village',
  40.7274254, -73.9861232);
insert into public.restaurants (id, apple_place_id, name, cuisine, neighborhood, latitude,
  longitude)
values ('ce600a3b-8d04-efab-c6a1-da4c98d0091f', 'I3A92FC57BC7219D4',
  'Ninth Street Espresso', 'Coffee', 'Alphabet City',
  40.7250371, -73.9778181);
insert into public.restaurants (id, apple_place_id, name, cuisine, neighborhood, latitude,
  longitude)
values ('1fde6891-ac45-046c-6c35-23518ca4a070', 'I60A681E8E8E8C629',
  'Davey''s Ice Cream', 'Ice cream', 'East Village',
  40.7290106, -73.9865773);
insert into public.restaurants (id, apple_place_id, name, cuisine, neighborhood, latitude,
  longitude)
values ('7bf9573b-f8e4-ff4d-2347-7b04ace507b9', 'I323BEBCB706E787',
  'Morgenstern''s Finest Ice Cream', 'Ice cream', 'SoHo',
  40.7271524, -73.9999032);
insert into public.restaurants (id, apple_place_id, name, cuisine, neighborhood, latitude,
  longitude)
values ('f777f1be-989e-68ab-f360-645d8c05c3a7', 'I16F96E7F5702AB63',
  'Veniero''s Pastry', 'Cannoli', 'East Village',
  40.7294864, -73.9845085);

-- Rankings and bookmarks oldest first, as they would have happened
insert into public.rankings (id, user_id, restaurant_id, category, bucket, position,
  notes, dishes, ranked_at, updated_at)
values ('69859dcc-bc62-83df-88af-bd87c238c3eb',
  '6a9d5979-1091-e6c8-0d31-462119b94d7c', '281212ae-d94b-9137-c75a-f491735f8bc3',
  'restaurant', 'dislike', 3,
  '', '{}',
  date_trunc('day', now()) - interval '44 days', date_trunc('day', now()) - interval '44 days');
insert into public.rankings (id, user_id, restaurant_id, category, bucket, position,
  notes, dishes, ranked_at, updated_at)
values ('1e6b4db0-ec92-7cb8-b530-cdbba6546194',
  '6a9d5979-1091-e6c8-0d31-462119b94d7c', '6a1d96ea-044b-4070-0c0e-ed88590666cc',
  'restaurant', 'fine', 3,
  '', '{}',
  date_trunc('day', now()) - interval '42 days', date_trunc('day', now()) - interval '42 days');
insert into public.rankings (id, user_id, restaurant_id, category, bucket, position,
  notes, dishes, ranked_at, updated_at)
values ('681a6e37-f7ce-b2d3-47d5-2984f55f5687',
  '6a9d5979-1091-e6c8-0d31-462119b94d7c', 'ce600a3b-8d04-efab-c6a1-da4c98d0091f',
  'cafe', 'fine', 0,
  '', '{}',
  date_trunc('day', now()) - interval '41 days', date_trunc('day', now()) - interval '41 days');
insert into public.rankings (id, user_id, restaurant_id, category, bucket, position,
  notes, dishes, ranked_at, updated_at)
values ('5365ed55-98cb-3fa7-d5e9-2ef26009a183',
  '6a9d5979-1091-e6c8-0d31-462119b94d7c', '31027b53-8dfa-dcbf-5ed1-d9c0e7e16e1b',
  'restaurant', 'like', 1,
  '', '{}',
  date_trunc('day', now()) - interval '40 days', date_trunc('day', now()) - interval '40 days');
insert into public.rankings (id, user_id, restaurant_id, category, bucket, position,
  notes, dishes, ranked_at, updated_at)
values ('80fbe77f-b119-a689-34db-74706cac432d',
  '6a9d5979-1091-e6c8-0d31-462119b94d7c', '5ddd17cb-f639-2e61-aef1-98f4d1bb8b85',
  'bakery', 'like', 0,
  '', '{}',
  date_trunc('day', now()) - interval '39 days', date_trunc('day', now()) - interval '39 days');
insert into public.rankings (id, user_id, restaurant_id, category, bucket, position,
  notes, dishes, ranked_at, updated_at)
values ('9f21c22f-20df-fe8c-f779-88588715e810',
  '6a9d5979-1091-e6c8-0d31-462119b94d7c', '9e86ca82-ab0c-ccf4-738a-dfcf2235cad8',
  'restaurant', 'like', 5,
  '', '{}',
  date_trunc('day', now()) - interval '38 days', date_trunc('day', now()) - interval '38 days');
insert into public.rankings (id, user_id, restaurant_id, category, bucket, position,
  notes, dishes, ranked_at, updated_at)
values ('2f2b1e08-dfc2-113c-3244-2204a6b61b50',
  '6a9d5979-1091-e6c8-0d31-462119b94d7c', '74877b9c-8960-1714-f16a-b199d2f93f68',
  'bar', 'fine', 0,
  '', '{}',
  date_trunc('day', now()) - interval '37 days', date_trunc('day', now()) - interval '37 days');
insert into public.rankings (id, user_id, restaurant_id, category, bucket, position,
  notes, dishes, ranked_at, updated_at)
values ('5e3b2430-27c0-521c-f016-f7c2ebe10b28',
  '6a9d5979-1091-e6c8-0d31-462119b94d7c', '8c3b112c-b8bf-ed84-f03a-800ce7109d90',
  'restaurant', 'like', 9,
  '', '{}',
  date_trunc('day', now()) - interval '36 days', date_trunc('day', now()) - interval '36 days');
insert into public.rankings (id, user_id, restaurant_id, category, bucket, position,
  notes, dishes, ranked_at, updated_at)
values ('a38e3cad-33cd-e6a8-a399-aa40fe7b9fdc',
  '6a9d5979-1091-e6c8-0d31-462119b94d7c', '0341c181-4600-d930-47f7-69c9b603dc24',
  'restaurant', 'dislike', 0,
  '', '{}',
  date_trunc('day', now()) - interval '35 days', date_trunc('day', now()) - interval '35 days');
insert into public.rankings (id, user_id, restaurant_id, category, bucket, position,
  notes, dishes, ranked_at, updated_at)
values ('1311010c-6993-fecd-ea00-d47a41ee3521',
  '24988dad-a1ef-bc16-c249-960a168608c2', '281212ae-d94b-9137-c75a-f491735f8bc3',
  'restaurant', 'dislike', 0,
  '', '{}',
  date_trunc('day', now()) - interval '35 days', date_trunc('day', now()) - interval '35 days');
insert into public.rankings (id, user_id, restaurant_id, category, bucket, position,
  notes, dishes, ranked_at, updated_at)
values ('a43d45c7-8af3-df45-b727-d60af0730179',
  '6a9d5979-1091-e6c8-0d31-462119b94d7c', 'b187af24-6b52-2dcd-8ece-6e2979e406e1',
  'restaurant', 'fine', 0,
  '', '{}',
  date_trunc('day', now()) - interval '33 days', date_trunc('day', now()) - interval '33 days');
insert into public.rankings (id, user_id, restaurant_id, category, bucket, position,
  notes, dishes, ranked_at, updated_at)
values ('c0d1bc36-0f8c-308f-d069-b74d3e4166cb',
  '6a9d5979-1091-e6c8-0d31-462119b94d7c', '92138850-409e-e0a7-3ef8-b9f93f34da43',
  'restaurant', 'fine', 4,
  '', '{}',
  date_trunc('day', now()) - interval '31 days', date_trunc('day', now()) - interval '31 days');
insert into public.rankings (id, user_id, restaurant_id, category, bucket, position,
  notes, dishes, ranked_at, updated_at)
values ('b35a1a88-6e1e-4862-0186-ba139cdcda8e',
  '99e2cb9f-7a40-8404-da2f-6004fbfa34f0', '946d725d-50d5-83fe-ce0f-13b9369b9b32',
  'bakery', 'fine', 0,
  'Line for the cronut wasn''t worth it', array['Cronut']::text[],
  date_trunc('day', now()) - interval '31 days', date_trunc('day', now()) - interval '31 days');
insert into public.rankings (id, user_id, restaurant_id, category, bucket, position,
  notes, dishes, ranked_at, updated_at)
values ('4393ea7a-ffdc-baf2-4675-fc24bdc8c236',
  '6a9d5979-1091-e6c8-0d31-462119b94d7c', '6d262b80-a3ae-338a-8e8e-29c77ef2194e',
  'cafe', 'like', 0,
  '', '{}',
  date_trunc('day', now()) - interval '30 days', date_trunc('day', now()) - interval '30 days');
insert into public.rankings (id, user_id, restaurant_id, category, bucket, position,
  notes, dishes, ranked_at, updated_at)
values ('d6a4a0bd-3e9d-bc44-7808-3a2433a1b028',
  '95a07547-4e47-f889-2942-b48960ef489d', 'ce600a3b-8d04-efab-c6a1-da4c98d0091f',
  'cafe', 'like', 0,
  '', '{}',
  date_trunc('day', now()) - interval '30 days', date_trunc('day', now()) - interval '30 days');
insert into public.bookmarks (id, user_id, restaurant_id, category, created_at)
values ('4d8b488b-19c9-4d5d-dd79-14601aae9f81',
  '6a9d5979-1091-e6c8-0d31-462119b94d7c', '7bf9573b-f8e4-ff4d-2347-7b04ace507b9',
  'dessert', date_trunc('day', now()) - interval '30 days');
insert into public.rankings (id, user_id, restaurant_id, category, bucket, position,
  notes, dishes, ranked_at, updated_at)
values ('aea3b63b-75fd-d3c6-ad65-68839b76229a',
  '6a9d5979-1091-e6c8-0d31-462119b94d7c', '790e6572-03fc-fa3e-a591-cbc5dfd90932',
  'restaurant', 'like', 2,
  '', '{}',
  date_trunc('day', now()) - interval '29 days', date_trunc('day', now()) - interval '29 days');
insert into public.rankings (id, user_id, restaurant_id, category, bucket, position,
  notes, dishes, ranked_at, updated_at)
values ('4cdc5f7b-33e3-c4c2-25c7-be669f18786e',
  '6a9d5979-1091-e6c8-0d31-462119b94d7c', '72259de4-8b11-a5aa-98a2-4eb242ef7856',
  'bakery', 'like', 1,
  '', '{}',
  date_trunc('day', now()) - interval '28 days', date_trunc('day', now()) - interval '28 days');
insert into public.rankings (id, user_id, restaurant_id, category, bucket, position,
  notes, dishes, ranked_at, updated_at)
values ('4b15a2a0-834f-4821-46a5-cb522246878d',
  '227a5c61-fc34-f610-62c8-00393bad1754', 'bc610266-77ad-2dc1-d2af-fcbee8242dfd',
  'restaurant', 'dislike', 0,
  'Never again', '{}',
  date_trunc('day', now()) - interval '28 days', date_trunc('day', now()) - interval '28 days');
insert into public.rankings (id, user_id, restaurant_id, category, bucket, position,
  notes, dishes, ranked_at, updated_at)
values ('85ac5a86-a3c4-2805-685b-5d7fe66ff149',
  '6a9d5979-1091-e6c8-0d31-462119b94d7c', 'f348aba3-cf16-f55d-7125-675dafad11c1',
  'restaurant', 'like', 6,
  '', '{}',
  date_trunc('day', now()) - interval '27 days', date_trunc('day', now()) - interval '27 days');
insert into public.rankings (id, user_id, restaurant_id, category, bucket, position,
  notes, dishes, ranked_at, updated_at)
values ('70dddd17-256c-0e8e-5461-c946592e5fd2',
  '95a07547-4e47-f889-2942-b48960ef489d', '99dc4cff-82ed-7fbd-71d0-aac3422202e1',
  'restaurant', 'dislike', 0,
  'Dragged here for a birthday', '{}',
  date_trunc('day', now()) - interval '27 days', date_trunc('day', now()) - interval '27 days');
insert into public.rankings (id, user_id, restaurant_id, category, bucket, position,
  notes, dishes, ranked_at, updated_at)
values ('676afee3-5582-2aa7-77fa-612279bb7c93',
  '6a9d5979-1091-e6c8-0d31-462119b94d7c', '292df29c-c9bb-314f-02ff-3bb5f48a667b',
  'bar', 'like', 0,
  '', '{}',
  date_trunc('day', now()) - interval '26 days', date_trunc('day', now()) - interval '26 days');
insert into public.rankings (id, user_id, restaurant_id, category, bucket, position,
  notes, dishes, ranked_at, updated_at)
values ('b8ed84ef-921a-c752-1d7c-e160f1a418d6',
  '99e2cb9f-7a40-8404-da2f-6004fbfa34f0', '5a2e8ffe-c25b-ece6-5f0d-cff24e2c9782',
  'restaurant', 'fine', 0,
  '', array['Falafel sandwich']::text[],
  date_trunc('day', now()) - interval '26 days', date_trunc('day', now()) - interval '26 days');
insert into public.rankings (id, user_id, restaurant_id, category, bucket, position,
  notes, dishes, ranked_at, updated_at)
values ('51ea24dd-0789-6987-b7d7-3af83f2e03e3',
  '6a9d5979-1091-e6c8-0d31-462119b94d7c', '473d2592-d1db-c96f-50ad-30c66dbd7deb',
  'restaurant', 'like', 10,
  '', '{}',
  date_trunc('day', now()) - interval '25 days', date_trunc('day', now()) - interval '25 days');
insert into public.rankings (id, user_id, restaurant_id, category, bucket, position,
  notes, dishes, ranked_at, updated_at)
values ('90522581-e465-1299-c1fd-e9688fe5666d',
  'e8ffd51b-027d-523e-d20e-c4836fbc73fa', '92138850-409e-e0a7-3ef8-b9f93f34da43',
  'restaurant', 'fine', 0,
  'Late-night pierogi', array['Pierogi']::text[],
  date_trunc('day', now()) - interval '25 days', date_trunc('day', now()) - interval '25 days');
insert into public.rankings (id, user_id, restaurant_id, category, bucket, position,
  notes, dishes, ranked_at, updated_at)
values ('a8311220-f568-4765-341b-cbe4dd2dc1c9',
  '6a9d5979-1091-e6c8-0d31-462119b94d7c', '99dc4cff-82ed-7fbd-71d0-aac3422202e1',
  'restaurant', 'dislike', 1,
  '', '{}',
  date_trunc('day', now()) - interval '24 days', date_trunc('day', now()) - interval '24 days');
insert into public.rankings (id, user_id, restaurant_id, category, bucket, position,
  notes, dishes, ranked_at, updated_at)
values ('8dd3094c-df6c-c130-d816-3c1f9b146ccc',
  '038f0dfc-4f16-1f22-a0bd-e3d3cf303d66', 'af6251ec-0ccf-7656-1d40-21607e188092',
  'restaurant', 'fine', 0,
  'Pretty room, fine food', '{}',
  date_trunc('day', now()) - interval '23 days', date_trunc('day', now()) - interval '23 days');
insert into public.rankings (id, user_id, restaurant_id, category, bucket, position,
  notes, dishes, ranked_at, updated_at)
values ('6d65bcbb-5cec-35f7-9ac8-e2414b3c542b',
  '6a9d5979-1091-e6c8-0d31-462119b94d7c', '49c59c0d-4a1e-10cf-77c9-a270e94f2983',
  'restaurant', 'fine', 1,
  '', '{}',
  date_trunc('day', now()) - interval '22 days', date_trunc('day', now()) - interval '22 days');
insert into public.rankings (id, user_id, restaurant_id, category, bucket, position,
  notes, dishes, ranked_at, updated_at)
values ('01e72545-3544-3995-5f2a-4b082da42b19',
  '24988dad-a1ef-bc16-c249-960a168608c2', '31027b53-8dfa-dcbf-5ed1-d9c0e7e16e1b',
  'restaurant', 'fine', 0,
  'Pepperoni cups are good, the rest is okay', array['Spicy spring']::text[],
  date_trunc('day', now()) - interval '22 days', date_trunc('day', now()) - interval '22 days');
insert into public.rankings (id, user_id, restaurant_id, category, bucket, position,
  notes, dishes, ranked_at, updated_at)
values ('5e9756a9-3313-ef6d-8b50-a759b44dbe51',
  '227a5c61-fc34-f610-62c8-00393bad1754', 'b187af24-6b52-2dcd-8ece-6e2979e406e1',
  'restaurant', 'fine', 0,
  '', '{}',
  date_trunc('day', now()) - interval '21 days', date_trunc('day', now()) - interval '21 days');
insert into public.rankings (id, user_id, restaurant_id, category, bucket, position,
  notes, dishes, ranked_at, updated_at)
values ('a1e27e77-9307-078e-990a-8e705c0b750a',
  '6a9d5979-1091-e6c8-0d31-462119b94d7c', 'af6251ec-0ccf-7656-1d40-21607e188092',
  'restaurant', 'fine', 5,
  '', '{}',
  date_trunc('day', now()) - interval '20 days', date_trunc('day', now()) - interval '20 days');
insert into public.rankings (id, user_id, restaurant_id, category, bucket, position,
  notes, dishes, ranked_at, updated_at)
values ('e19978ef-ab8f-18d8-4a67-b703c67dd5cc',
  '95a07547-4e47-f889-2942-b48960ef489d', '49c59c0d-4a1e-10cf-77c9-a270e94f2983',
  'restaurant', 'fine', 0,
  '', '{}',
  date_trunc('day', now()) - interval '20 days', date_trunc('day', now()) - interval '20 days');
insert into public.bookmarks (id, user_id, restaurant_id, category, created_at)
values ('6e177400-e734-93db-e181-e947db3101bf',
  '6a9d5979-1091-e6c8-0d31-462119b94d7c', 'f777f1be-989e-68ab-f360-645d8c05c3a7',
  'dessert', date_trunc('day', now()) - interval '20 days');
insert into public.rankings (id, user_id, restaurant_id, category, bucket, position,
  notes, dishes, ranked_at, updated_at)
values ('aca8b354-9839-0fe9-c1d0-6a07f8fc1e35',
  '6a9d5979-1091-e6c8-0d31-462119b94d7c', '112b3320-6258-1141-659f-9882ceaaf68d',
  'cafe', 'like', 1,
  '', '{}',
  date_trunc('day', now()) - interval '19 days', date_trunc('day', now()) - interval '19 days');
insert into public.rankings (id, user_id, restaurant_id, category, bucket, position,
  notes, dishes, ranked_at, updated_at)
values ('a9825740-6d2b-e407-76ab-3b7bfb276b13',
  'e8ffd51b-027d-523e-d20e-c4836fbc73fa', '5ddd17cb-f639-2e61-aef1-98f4d1bb8b85',
  'bakery', 'fine', 0,
  'Too sweet for me', '{}',
  date_trunc('day', now()) - interval '19 days', date_trunc('day', now()) - interval '19 days');
insert into public.rankings (id, user_id, restaurant_id, category, bucket, position,
  notes, dishes, ranked_at, updated_at)
values ('a160db68-964c-8555-3e8d-f80dc42b6ef1',
  '6a9d5979-1091-e6c8-0d31-462119b94d7c', '28f9aa82-d7b6-414d-1345-07797419ed69',
  'restaurant', 'like', 3,
  '', '{}',
  date_trunc('day', now()) - interval '18 days', date_trunc('day', now()) - interval '18 days');
insert into public.rankings (id, user_id, restaurant_id, category, bucket, position,
  notes, dishes, ranked_at, updated_at)
values ('a4a72826-cff7-6a65-a6bb-54cd2c4bf459',
  '95a07547-4e47-f889-2942-b48960ef489d', 'f1ce75cd-d1d5-eaf6-dc79-d0d67d30202a',
  'bar', 'fine', 0,
  '', array['Dark ale']::text[],
  date_trunc('day', now()) - interval '18 days', date_trunc('day', now()) - interval '18 days');
insert into public.rankings (id, user_id, restaurant_id, category, bucket, position,
  notes, dishes, ranked_at, updated_at)
values ('2a58eba4-ac6c-6020-895a-ca4e6cbc7ee4',
  '6a9d5979-1091-e6c8-0d31-462119b94d7c', '1d26a064-34d1-afb8-09d6-e5d7b3f4751c',
  'bakery', 'like', 2,
  '', '{}',
  date_trunc('day', now()) - interval '17 days', date_trunc('day', now()) - interval '17 days');
insert into public.rankings (id, user_id, restaurant_id, category, bucket, position,
  notes, dishes, ranked_at, updated_at)
values ('5ac36bb2-a407-a9b6-958d-e9dcbeb640d2',
  '24988dad-a1ef-bc16-c249-960a168608c2', '74877b9c-8960-1714-f16a-b199d2f93f68',
  'bar', 'like', 0,
  'Bartenders are the show', '{}',
  date_trunc('day', now()) - interval '17 days', date_trunc('day', now()) - interval '17 days');
insert into public.rankings (id, user_id, restaurant_id, category, bucket, position,
  notes, dishes, ranked_at, updated_at)
values ('acd5ad26-5305-12d4-98fb-2f50d98d7fb0',
  '6a9d5979-1091-e6c8-0d31-462119b94d7c', 'cf6e2a7a-0b77-4b8c-5c27-2946e8a34a68',
  'restaurant', 'like', 7,
  '', '{}',
  date_trunc('day', now()) - interval '16 days', date_trunc('day', now()) - interval '16 days');
insert into public.rankings (id, user_id, restaurant_id, category, bucket, position,
  notes, dishes, ranked_at, updated_at)
values ('0939d8d9-ce73-9da2-aa36-1731afbc6c6e',
  '038f0dfc-4f16-1f22-a0bd-e3d3cf303d66', '6a5d481c-8eb6-466c-8673-f94eee48e698',
  'restaurant', 'like', 0,
  '', array['Thai disco fries']::text[],
  date_trunc('day', now()) - interval '16 days', date_trunc('day', now()) - interval '16 days');
insert into public.rankings (id, user_id, restaurant_id, category, bucket, position,
  notes, dishes, ranked_at, updated_at)
values ('b97876fc-2172-2ca1-3c81-975aac03511d',
  '227a5c61-fc34-f610-62c8-00393bad1754', '112b3320-6258-1141-659f-9882ceaaf68d',
  'cafe', 'fine', 0,
  '', '{}',
  date_trunc('day', now()) - interval '16 days', date_trunc('day', now()) - interval '16 days');
insert into public.rankings (id, user_id, restaurant_id, category, bucket, position,
  notes, dishes, ranked_at, updated_at)
values ('178fa436-219d-dd0a-b63f-0dfb1ff8e466',
  '6a9d5979-1091-e6c8-0d31-462119b94d7c', 'aba0a57d-b9cd-ba62-4134-a7d762d6631e',
  'bar', 'like', 1,
  '', '{}',
  date_trunc('day', now()) - interval '15 days', date_trunc('day', now()) - interval '15 days');
insert into public.rankings (id, user_id, restaurant_id, category, bucket, position,
  notes, dishes, ranked_at, updated_at)
values ('ebc0b4ce-c148-00c5-d0f4-56eca94588d9',
  'e8ffd51b-027d-523e-d20e-c4836fbc73fa', 'f777f1be-989e-68ab-f360-645d8c05c3a7',
  'dessert', 'like', 0,
  '', array['Cannoli']::text[],
  date_trunc('day', now()) - interval '15 days', date_trunc('day', now()) - interval '15 days');
insert into public.rankings (id, user_id, restaurant_id, category, bucket, position,
  notes, dishes, ranked_at, updated_at)
values ('dcaac5e5-f982-0980-df23-4bd9a478ae24',
  '6a9d5979-1091-e6c8-0d31-462119b94d7c', 'fee53720-7a2b-61c8-3201-f8b10115ffac',
  'restaurant', 'like', 11,
  '', '{}',
  date_trunc('day', now()) - interval '14 days', date_trunc('day', now()) - interval '14 days');
insert into public.rankings (id, user_id, restaurant_id, category, bucket, position,
  notes, dishes, ranked_at, updated_at)
values ('a2760ac0-adcd-f956-544b-b5192c0574f2',
  '95a07547-4e47-f889-2942-b48960ef489d', '28f9aa82-d7b6-414d-1345-07797419ed69',
  'restaurant', 'like', 0,
  '', array['Adobada taco']::text[],
  date_trunc('day', now()) - interval '14 days', date_trunc('day', now()) - interval '14 days');
insert into public.rankings (id, user_id, restaurant_id, category, bucket, position,
  notes, dishes, ranked_at, updated_at)
values ('17f499f8-8a7d-a979-cd0c-84a442bd0cf5',
  '6a9d5979-1091-e6c8-0d31-462119b94d7c', 'bc610266-77ad-2dc1-d2af-fcbee8242dfd',
  'restaurant', 'dislike', 2,
  '', '{}',
  date_trunc('day', now()) - interval '13 days', date_trunc('day', now()) - interval '13 days');
insert into public.rankings (id, user_id, restaurant_id, category, bucket, position,
  notes, dishes, ranked_at, updated_at)
values ('8b4da738-1866-b6f3-8177-ca4bf0abed8f',
  '24988dad-a1ef-bc16-c249-960a168608c2', '741bfee9-378a-02f9-86d2-2f94fde2eb5d',
  'restaurant', 'like', 0,
  '', array['Plain slice']::text[],
  date_trunc('day', now()) - interval '13 days', date_trunc('day', now()) - interval '13 days');
insert into public.rankings (id, user_id, restaurant_id, category, bucket, position,
  notes, dishes, ranked_at, updated_at)
values ('3527d8b3-2765-1253-1d73-66f35ed851df',
  '038f0dfc-4f16-1f22-a0bd-e3d3cf303d66', '7bf9573b-f8e4-ff4d-2347-7b04ace507b9',
  'dessert', 'like', 0,
  '', array['Salt & pepper pinenut']::text[],
  date_trunc('day', now()) - interval '12 days', date_trunc('day', now()) - interval '12 days');
insert into public.rankings (id, user_id, restaurant_id, category, bucket, position,
  notes, dishes, ranked_at, updated_at)
values ('99221d14-34fc-c910-b717-2e66402b503c',
  '227a5c61-fc34-f610-62c8-00393bad1754', '6a1d96ea-044b-4070-0c0e-ed88590666cc',
  'restaurant', 'fine', 1,
  '', array['Crab soup dumplings']::text[],
  date_trunc('day', now()) - interval '12 days', date_trunc('day', now()) - interval '12 days');
insert into public.rankings (id, user_id, restaurant_id, category, bucket, position,
  notes, dishes, ranked_at, updated_at)
values ('1736d381-3d00-8bae-c9f1-a57d41e9f98a',
  '6a9d5979-1091-e6c8-0d31-462119b94d7c', '5a2e8ffe-c25b-ece6-5f0d-cff24e2c9782',
  'restaurant', 'fine', 2,
  '', '{}',
  date_trunc('day', now()) - interval '11 days', date_trunc('day', now()) - interval '11 days');
insert into public.rankings (id, user_id, restaurant_id, category, bucket, position,
  notes, dishes, ranked_at, updated_at)
values ('2bca8f47-dee3-5f93-340c-597f3636dac7',
  'e8ffd51b-027d-523e-d20e-c4836fbc73fa', '3fdd7f34-b122-48e9-8e15-e541abcd84b5',
  'restaurant', 'like', 0,
  '', array['Pork soup dumplings']::text[],
  date_trunc('day', now()) - interval '11 days', date_trunc('day', now()) - interval '11 days');
insert into public.rankings (id, user_id, restaurant_id, category, bucket, position,
  notes, dishes, ranked_at, updated_at)
values ('f6aaa3b6-a3d1-17e4-e588-d6d1d0e77f68',
  '6a9d5979-1091-e6c8-0d31-462119b94d7c', '1fde6891-ac45-046c-6c35-23518ca4a070',
  'dessert', 'fine', 0,
  '', '{}',
  date_trunc('day', now()) - interval '10 days', date_trunc('day', now()) - interval '10 days');
insert into public.rankings (id, user_id, restaurant_id, category, bucket, position,
  notes, dishes, ranked_at, updated_at)
values ('8d6a05c4-442c-4e88-2852-02c2912f8804',
  '99e2cb9f-7a40-8404-da2f-6004fbfa34f0', '9e86ca82-ab0c-ccf4-738a-dfcf2235cad8',
  'restaurant', 'like', 0,
  'Back for another bagel', '{}',
  date_trunc('day', now()) - interval '10 days', date_trunc('day', now()) - interval '0 days');
insert into public.rankings (id, user_id, restaurant_id, category, bucket, position,
  notes, dishes, ranked_at, updated_at)
values ('36feba4e-552f-5d51-057d-c0046d0fd5bd',
  '6a9d5979-1091-e6c8-0d31-462119b94d7c', '3fdd7f34-b122-48e9-8e15-e541abcd84b5',
  'restaurant', 'like', 0,
  '', '{}',
  date_trunc('day', now()) - interval '9 days', date_trunc('day', now()) - interval '9 days');
insert into public.rankings (id, user_id, restaurant_id, category, bucket, position,
  notes, dishes, ranked_at, updated_at)
values ('21dbb6cf-7c7a-605a-1658-b0bf3fe1589e',
  '038f0dfc-4f16-1f22-a0bd-e3d3cf303d66', 'fee53720-7a2b-61c8-3201-f8b10115ffac',
  'restaurant', 'like', 1,
  'Still the best salad in the city', array['Insalata verde']::text[],
  date_trunc('day', now()) - interval '9 days', date_trunc('day', now()) - interval '1 days');
insert into public.rankings (id, user_id, restaurant_id, category, bucket, position,
  notes, dishes, ranked_at, updated_at)
values ('86c5e6ca-91ef-64a6-c995-ff6241ff671a',
  '99e2cb9f-7a40-8404-da2f-6004fbfa34f0', '72259de4-8b11-a5aa-98a2-4eb242ef7856',
  'bakery', 'like', 0,
  'Wild croissant flavors', '{}',
  date_trunc('day', now()) - interval '9 days', date_trunc('day', now()) - interval '9 days');
insert into public.rankings (id, user_id, restaurant_id, category, bucket, position,
  notes, dishes, ranked_at, updated_at)
values ('4a53047c-e41d-1476-9731-5f723d33fa8a',
  '6a9d5979-1091-e6c8-0d31-462119b94d7c', '946d725d-50d5-83fe-ce0f-13b9369b9b32',
  'bakery', 'fine', 0,
  '', '{}',
  date_trunc('day', now()) - interval '8 days', date_trunc('day', now()) - interval '8 days');
insert into public.rankings (id, user_id, restaurant_id, category, bucket, position,
  notes, dishes, ranked_at, updated_at)
values ('268f888a-4e6e-b769-7b71-09f0d355286d',
  '24988dad-a1ef-bc16-c249-960a168608c2', '292df29c-c9bb-314f-02ff-3bb5f48a667b',
  'bar', 'like', 1,
  '', '{}',
  date_trunc('day', now()) - interval '8 days', date_trunc('day', now()) - interval '8 days');
insert into public.bookmarks (id, user_id, restaurant_id, category, created_at)
values ('6f3cf3c5-482d-142b-cf68-493644a57b17',
  '99e2cb9f-7a40-8404-da2f-6004fbfa34f0', '549022ca-c0e1-65e7-8a55-014fcdacd123',
  'bar', date_trunc('day', now()) - interval '8 days');
insert into public.rankings (id, user_id, restaurant_id, category, bucket, position,
  notes, dishes, ranked_at, updated_at)
values ('43e0875d-be33-de71-3af3-a17565b7f4f5',
  '6a9d5979-1091-e6c8-0d31-462119b94d7c', '741bfee9-378a-02f9-86d2-2f94fde2eb5d',
  'restaurant', 'like', 4,
  '', '{}',
  date_trunc('day', now()) - interval '7 days', date_trunc('day', now()) - interval '7 days');
insert into public.rankings (id, user_id, restaurant_id, category, bucket, position,
  notes, dishes, ranked_at, updated_at)
values ('2485cbf0-a2f6-123c-f027-ab540841fa28',
  'e8ffd51b-027d-523e-d20e-c4836fbc73fa', '6d262b80-a3ae-338a-8e8e-29c77ef2194e',
  'cafe', 'like', 0,
  '', array['Olive oil cake']::text[],
  date_trunc('day', now()) - interval '7 days', date_trunc('day', now()) - interval '7 days');
insert into public.rankings (id, user_id, restaurant_id, category, bucket, position,
  notes, dishes, ranked_at, updated_at)
values ('84e89074-ae42-014e-ddaa-97fdf3ed6122',
  '6a9d5979-1091-e6c8-0d31-462119b94d7c', 'f1ce75cd-d1d5-eaf6-dc79-d0d67d30202a',
  'bar', 'dislike', 0,
  '', '{}',
  date_trunc('day', now()) - interval '6 days', date_trunc('day', now()) - interval '6 days');
insert into public.rankings (id, user_id, restaurant_id, category, bucket, position,
  notes, dishes, ranked_at, updated_at)
values ('d10cbfa6-0618-7938-4c57-7182f118ea44',
  '95a07547-4e47-f889-2942-b48960ef489d', '549022ca-c0e1-65e7-8a55-014fcdacd123',
  'bar', 'like', 0,
  'No menu, just tell them what you like', '{}',
  date_trunc('day', now()) - interval '6 days', date_trunc('day', now()) - interval '6 days');
insert into public.rankings (id, user_id, restaurant_id, category, bucket, position,
  notes, dishes, ranked_at, updated_at)
values ('5301562e-3611-3dc2-f2c5-99a6f52e882e',
  '227a5c61-fc34-f610-62c8-00393bad1754', 'aba0a57d-b9cd-ba62-4134-a7d762d6631e',
  'bar', 'like', 0,
  'Enter through the phone booth', '{}',
  date_trunc('day', now()) - interval '6 days', date_trunc('day', now()) - interval '6 days');
insert into public.rankings (id, user_id, restaurant_id, category, bucket, position,
  notes, dishes, ranked_at, updated_at)
values ('f8e33e12-a315-d904-9336-74e7d89ddcb0',
  '6a9d5979-1091-e6c8-0d31-462119b94d7c', '6a5d481c-8eb6-466c-8673-f94eee48e698',
  'restaurant', 'like', 8,
  '', '{}',
  date_trunc('day', now()) - interval '5 days', date_trunc('day', now()) - interval '5 days');
insert into public.rankings (id, user_id, restaurant_id, category, bucket, position,
  notes, dishes, ranked_at, updated_at)
values ('eae72989-bcf2-df41-9806-ed05fa1a9015',
  '24988dad-a1ef-bc16-c249-960a168608c2', 'b3bac462-a7fc-2b5b-8e5d-82dec8b86557',
  'restaurant', 'like', 1,
  'Calzone > pizza here', array['Calzone']::text[],
  date_trunc('day', now()) - interval '5 days', date_trunc('day', now()) - interval '5 days');
insert into public.rankings (id, user_id, restaurant_id, category, bucket, position,
  notes, dishes, ranked_at, updated_at)
values ('7571526b-0472-1a1f-1209-bee2963e02db',
  '6a9d5979-1091-e6c8-0d31-462119b94d7c', '549022ca-c0e1-65e7-8a55-014fcdacd123',
  'bar', 'like', 2,
  '', '{}',
  date_trunc('day', now()) - interval '4 days', date_trunc('day', now()) - interval '4 days');
insert into public.rankings (id, user_id, restaurant_id, category, bucket, position,
  notes, dishes, ranked_at, updated_at)
values ('33dab419-df80-3fd7-a9a7-61be56e0d803',
  '038f0dfc-4f16-1f22-a0bd-e3d3cf303d66', '112b3320-6258-1141-659f-9882ceaaf68d',
  'cafe', 'like', 0,
  'Cardamom bun before work', array['Cardamom bun']::text[],
  date_trunc('day', now()) - interval '4 days', date_trunc('day', now()) - interval '4 days');
insert into public.rankings (id, user_id, restaurant_id, category, bucket, position,
  notes, dishes, ranked_at, updated_at)
values ('4c272140-2db4-bba0-102a-4d88da7410fc',
  '99e2cb9f-7a40-8404-da2f-6004fbfa34f0', '1fde6891-ac45-046c-6c35-23518ca4a070',
  'dessert', 'like', 0,
  '', array['Brown butter']::text[],
  date_trunc('day', now()) - interval '4 days', date_trunc('day', now()) - interval '4 days');
insert into public.bookmarks (id, user_id, restaurant_id, category, created_at)
values ('94ce2f0e-089a-2f26-00bb-7a7eca840362',
  '95a07547-4e47-f889-2942-b48960ef489d', 'f348aba3-cf16-f55d-7125-675dafad11c1',
  'restaurant', date_trunc('day', now()) - interval '4 days');
insert into public.rankings (id, user_id, restaurant_id, category, bucket, position,
  notes, dishes, ranked_at, updated_at)
values ('7981ecf5-a1a3-2e03-3c53-cf2beedf36bf',
  '6a9d5979-1091-e6c8-0d31-462119b94d7c', 'b3bac462-a7fc-2b5b-8e5d-82dec8b86557',
  'restaurant', 'like', 12,
  '', '{}',
  date_trunc('day', now()) - interval '3 days', date_trunc('day', now()) - interval '3 days');
insert into public.rankings (id, user_id, restaurant_id, category, bucket, position,
  notes, dishes, ranked_at, updated_at)
values ('26ee0062-87c5-0c33-7a34-db073814736f',
  'e8ffd51b-027d-523e-d20e-c4836fbc73fa', 'f348aba3-cf16-f55d-7125-675dafad11c1',
  'restaurant', 'like', 1,
  'Cold udon on a hot day', array['Kitsune udon']::text[],
  date_trunc('day', now()) - interval '3 days', date_trunc('day', now()) - interval '3 days');
insert into public.rankings (id, user_id, restaurant_id, category, bucket, position,
  notes, dishes, ranked_at, updated_at)
values ('6f386193-d502-03ac-9053-75400c1ba558',
  '95a07547-4e47-f889-2942-b48960ef489d', '473d2592-d1db-c96f-50ad-30c66dbd7deb',
  'restaurant', 'like', 1,
  'Pastrami lives up to it', array['Pastrami on rye']::text[],
  date_trunc('day', now()) - interval '2 days', date_trunc('day', now()) - interval '2 days');
insert into public.rankings (id, user_id, restaurant_id, category, bucket, position,
  notes, dishes, ranked_at, updated_at)
values ('0a8b37c7-849e-9fb8-8014-4677ccb86c7c',
  '99e2cb9f-7a40-8404-da2f-6004fbfa34f0', 'cf6e2a7a-0b77-4b8c-5c27-2946e8a34a68',
  'restaurant', 'like', 1,
  'Shrimp heads!', array['Fried shrimp heads']::text[],
  date_trunc('day', now()) - interval '2 days', date_trunc('day', now()) - interval '2 days');
insert into public.bookmarks (id, user_id, restaurant_id, category, created_at)
values ('545ef2cc-8329-7c7e-a9f5-334d121455e2',
  'e8ffd51b-027d-523e-d20e-c4836fbc73fa', 'fee53720-7a2b-61c8-3201-f8b10115ffac',
  'restaurant', date_trunc('day', now()) - interval '2 days');
insert into public.bookmarks (id, user_id, restaurant_id, category, created_at)
values ('2d51870b-b8b3-25bb-0390-1529f8cc5017',
  '0e3d7171-9d52-c351-777a-925d9d0738a5', 'fee53720-7a2b-61c8-3201-f8b10115ffac',
  'restaurant', date_trunc('day', now()) - interval '2 days');
insert into public.rankings (id, user_id, restaurant_id, category, bucket, position,
  notes, dishes, ranked_at, updated_at)
values ('15f06279-7e47-139e-70f4-70827978583a',
  'e8ffd51b-027d-523e-d20e-c4836fbc73fa', '1d26a064-34d1-afb8-09d6-e5d7b3f4751c',
  'bakery', 'like', 0,
  'Chocolate babka, obviously', array['Chocolate babka']::text[],
  date_trunc('day', now()) - interval '1 days', date_trunc('day', now()) - interval '1 days');
insert into public.rankings (id, user_id, restaurant_id, category, bucket, position,
  notes, dishes, ranked_at, updated_at)
values ('0ac7b66c-19b8-7e9e-ae95-9b422ca3ff42',
  '227a5c61-fc34-f610-62c8-00393bad1754', '790e6572-03fc-fa3e-a591-cbc5dfd90932',
  'restaurant', 'like', 0,
  'Best veggie burger I''ve had', array['Superiority burger', 'Burnt broccoli salad']::text[],
  date_trunc('day', now()) - interval '1 days', date_trunc('day', now()) - interval '1 days');
insert into public.bookmarks (id, user_id, restaurant_id, category, created_at)
values ('3c662040-5ac2-692d-3692-08cf533bd681',
  '038f0dfc-4f16-1f22-a0bd-e3d3cf303d66', 'b3bac462-a7fc-2b5b-8e5d-82dec8b86557',
  'restaurant', date_trunc('day', now()) - interval '1 days');
insert into public.rankings (id, user_id, restaurant_id, category, bucket, position,
  notes, dishes, ranked_at, updated_at)
values ('037add65-a260-cca2-d1a0-4d5af7be280e',
  '038f0dfc-4f16-1f22-a0bd-e3d3cf303d66', '8c3b112c-b8bf-ed84-f03a-800ce7109d90',
  'restaurant', 'like', 2,
  'Goat neck was unreal. Go with a group.', array['Gurda kapoora', 'Goat neck']::text[],
  date_trunc('day', now()) - interval '0 days', date_trunc('day', now()) - interval '0 days');

-- Bookmarks of places a follower ranked later, which the bookmark trigger couldn't see yet
insert into public.inbox_items (recipient_id, actor_id, kind, bookmark_id, created_at)
select f.follower_id, b.user_id, 'bookmarked_your_place', b.id, b.created_at
from public.bookmarks b
join public.follows f on f.followee_id = b.user_id and f.status = 'accepted'
join public.rankings r on r.user_id = f.follower_id and r.restaurant_id = b.restaurant_id
on conflict do nothing;
