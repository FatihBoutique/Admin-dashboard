-- FATIH BUSINESS administration platform — initial schema
-- Run in Supabase SQL Editor. This schema does not modify the existing public-card project.
create extension if not exists pgcrypto;

create table if not exists public.admin_users (
  id uuid primary key default gen_random_uuid(),
  auth_user_id uuid not null unique references auth.users(id) on delete cascade,
  display_name text not null,
  role text not null default 'super_admin' check (role in ('super_admin')),
  is_active boolean not null default true,
  created_at timestamptz not null default now()
);

create table if not exists public.members (
  id uuid primary key default gen_random_uuid(),
  full_name text not null,
  role text,
  slug text not null unique check (slug ~ '^[a-z0-9]+(-[a-z0-9]+)*$'),
  status text not null default 'draft' check (status in ('draft','published','archived')),
  profile_data jsonb not null default '{}'::jsonb,
  created_by uuid references auth.users(id),
  updated_by uuid references auth.users(id),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.business_sections (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  slug text not null unique check (slug ~ '^[a-z0-9]+(-[a-z0-9]+)*$'),
  section_type text not null check (section_type in ('business_division','service','brand','project','custom')),
  description text,
  content jsonb not null default '{}'::jsonb,
  is_active boolean not null default true,
  sort_order integer not null default 0,
  created_by uuid references auth.users(id),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.member_section_assignments (
  member_id uuid not null references public.members(id) on delete cascade,
  section_id uuid not null references public.business_sections(id) on delete cascade,
  display_order integer not null default 0,
  is_visible boolean not null default true,
  created_at timestamptz not null default now(),
  primary key(member_id, section_id)
);

create table if not exists public.member_colleagues (
  id uuid primary key default gen_random_uuid(),
  member_id uuid not null references public.members(id) on delete cascade,
  colleague_id uuid not null references public.members(id) on delete cascade,
  display_order integer not null default 0,
  is_visible boolean not null default true,
  relationship_label text,
  created_at timestamptz not null default now(),
  unique(member_id, colleague_id),
  check(member_id <> colleague_id)
);

create table if not exists public.drafts (
  id uuid primary key default gen_random_uuid(),
  title text not null default 'Draft',
  scope text not null default 'global' check (scope in ('global','member','section')),
  member_id uuid references public.members(id) on delete cascade,
  section_id uuid references public.business_sections(id) on delete cascade,
  content jsonb not null default '{}'::jsonb,
  revision integer not null default 1,
  based_on_version_id uuid,
  updated_by uuid references auth.users(id),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  check ((scope='member' and member_id is not null and section_id is null) or (scope='section' and section_id is not null and member_id is null) or (scope='global' and member_id is null and section_id is null))
);

create table if not exists public.translations (
  id uuid primary key default gen_random_uuid(),
  entity_type text not null check (entity_type in ('member','section','shared')),
  entity_id uuid,
  field_path text not null,
  source_language text not null check (source_language in ('fr','en')),
  target_language text not null check (target_language in ('fr','en')),
  source_text text not null,
  translated_text text,
  translation_status text not null default 'not_translated' check (translation_status in ('translated','reviewed','needs_review','not_translated')),
  translation_provider text,
  translation_updated_at timestamptz,
  translation_source_hash text,
  manually_edited boolean not null default false,
  updated_by uuid references auth.users(id),
  updated_at timestamptz not null default now(),
  check(source_language <> target_language),
  unique(entity_type, entity_id, field_path, target_language)
);

create table if not exists public.media_assets (
  id uuid primary key default gen_random_uuid(),
  storage_path text not null unique,
  original_filename text not null,
  mime_type text not null,
  size_bytes bigint not null check(size_bytes >= 0),
  alt_text jsonb not null default '{}'::jsonb,
  uploaded_by uuid references auth.users(id),
  created_at timestamptz not null default now()
);

create table if not exists public.published_versions (
  id uuid primary key default gen_random_uuid(),
  version_number bigint generated always as identity unique,
  label text,
  snapshot jsonb not null,
  published_by uuid references auth.users(id),
  published_at timestamptz not null default now(),
  is_current boolean not null default false
);

alter table public.drafts add constraint drafts_based_on_version_fk
  foreign key (based_on_version_id) references public.published_versions(id) on delete set null;

create unique index if not exists one_current_published_version on public.published_versions(is_current) where is_current = true;

create table if not exists public.publication_events (
  id uuid primary key default gen_random_uuid(),
  event_type text not null check (event_type in ('backup_created','publish_succeeded','publish_failed','restore_draft_created')),
  status text not null check (status in ('success','failed')),
  version_id uuid references public.published_versions(id) on delete set null,
  details jsonb not null default '{}'::jsonb,
  performed_by uuid references auth.users(id),
  created_at timestamptz not null default now()
);

create or replace function public.is_fatih_admin()
returns boolean language sql stable security definer set search_path = public
as $$ select exists (select 1 from public.admin_users where auth_user_id = auth.uid() and is_active = true); $$;
revoke all on function public.is_fatih_admin() from public;
grant execute on function public.is_fatih_admin() to authenticated;

-- updated_at helper
create or replace function public.set_updated_at()
returns trigger language plpgsql as $$ begin new.updated_at = now(); return new; end; $$;
DO $$ DECLARE t text; BEGIN
  FOREACH t IN ARRAY ARRAY['members','business_sections','drafts','translations'] LOOP
    EXECUTE format('drop trigger if exists set_%I_updated_at on public.%I',t,t);
    EXECUTE format('create trigger set_%I_updated_at before update on public.%I for each row execute function public.set_updated_at()',t,t);
  END LOOP;
END $$;

-- Enable RLS on all application tables.
DO $$ DECLARE t text; BEGIN
  FOREACH t IN ARRAY ARRAY['admin_users','members','business_sections','member_section_assignments','member_colleagues','drafts','translations','media_assets','published_versions','publication_events'] LOOP
    EXECUTE format('alter table public.%I enable row level security',t);
    EXECUTE format('drop policy if exists admin_all on public.%I',t);
    EXECUTE format('create policy admin_all on public.%I for all to authenticated using (public.is_fatih_admin()) with check (public.is_fatih_admin())',t);
  END LOOP;
END $$;

-- Authenticated administrator can inspect their own admin row; no public signup/admin escalation.
drop policy if exists admin_self_read on public.admin_users;
create policy admin_self_read on public.admin_users for select to authenticated using (auth_user_id = auth.uid());

-- Private media bucket. Files remain private until a future publication process creates public derivatives.
insert into storage.buckets(id,name,public,file_size_limit,allowed_mime_types)
values ('fatih-business-media','fatih-business-media',false,10485760,array['image/jpeg','image/png','image/webp','image/avif'])
on conflict (id) do nothing;
drop policy if exists fatih_media_admin_all on storage.objects;
create policy fatih_media_admin_all on storage.objects for all to authenticated
using (bucket_id='fatih-business-media' and public.is_fatih_admin())
with check (bucket_id='fatih-business-media' and public.is_fatih_admin());

-- BOOTSTRAP: after creating Gabio's user in Supabase Authentication, copy its UUID and run:
-- insert into public.admin_users(auth_user_id, display_name) values ('AUTH-USER-UUID-HERE', 'Gabio');
-- Do not enable public signup. Do not expose service_role credentials in config.js.
