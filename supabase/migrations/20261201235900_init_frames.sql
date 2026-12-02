-- KoiFlame Frames
-- Albums, members, photos, frames, and a private Storage bucket.
--
-- Run this once in the Supabase SQL editor (or with `supabase db push`)
-- on a new project. It does not connect anywhere by itself.
--
-- Access model:
--   * Only signed-in album members can read an album or its photos.
--   * Joining requires the album PIN, checked inside join_album.
--   * The album owner and the person who uploaded a photo can remove it.
--   * Frames are private to the signed-in user who created them.
--   * anon has no table grants. The service role is for the dashboard only
--     and must never ship inside the app.

create schema if not exists private;

revoke all on schema private from public;
grant usage on schema private to authenticated, service_role;

-- ---------------------------------------------------------------------------
-- Tables
-- ---------------------------------------------------------------------------

create table public.profiles (
  id uuid primary key references auth.users (id) on delete cascade,
  display_name text not null check (char_length(display_name) between 1 and 40),
  created_at timestamptz not null default now()
);

create table public.albums (
  id uuid primary key default gen_random_uuid(),
  name text not null check (char_length(name) between 1 and 60),
  owner_id uuid not null references auth.users (id) on delete cascade,
  pin text not null check (pin ~ '^[A-HJ-NP-Z2-9]{6}$'),
  created_at timestamptz not null default now(),
  constraint albums_pin_key unique (pin)
);

create table public.album_members (
  album_id uuid not null references public.albums (id) on delete cascade,
  user_id uuid not null references auth.users (id) on delete cascade,
  role text not null check (role in ('owner', 'member')),
  joined_at timestamptz not null default now(),
  primary key (album_id, user_id)
);

create table public.photos (
  id uuid primary key default gen_random_uuid(),
  album_id uuid not null references public.albums (id) on delete cascade,
  storage_path text not null,
  uploaded_by uuid not null references auth.users (id) on delete cascade,
  created_at timestamptz not null default now(),
  constraint photos_storage_path_key unique (storage_path)
);

create table public.frames (
  id uuid primary key,
  user_id uuid not null references auth.users (id) on delete cascade,
  album_id uuid references public.albums (id) on delete set null,
  name text not null default 'Frame' check (char_length(name) between 1 and 40),
  seconds_per_slide integer not null default 10 check (seconds_per_slide between 3 and 120),
  shuffle boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index albums_owner_id_idx on public.albums (owner_id);
create index album_members_user_id_idx on public.album_members (user_id);
create index photos_album_id_created_at_idx on public.photos (album_id, created_at);
create index photos_uploaded_by_idx on public.photos (uploaded_by);
create index frames_user_id_idx on public.frames (user_id);
create index frames_album_id_idx on public.frames (album_id);

-- DELETE events must include album_id so Realtime filters still match.
alter table public.photos replica identity full;

-- ---------------------------------------------------------------------------
-- Helpers (private schema, not exposed through the Data API)
-- security definer so membership checks do not recurse through RLS.
-- Each one checks auth.uid() and does not return other people's rows.
-- ---------------------------------------------------------------------------

create or replace function private.is_album_member(target_album uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1
    from public.album_members as member
    where member.album_id = target_album
      and member.user_id = (select auth.uid())
  );
$$;

create or replace function private.is_album_owner(target_album uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1
    from public.albums as album
    where album.id = target_album
      and album.owner_id = (select auth.uid())
  );
$$;

create or replace function private.album_id_from_storage_name(object_name text)
returns uuid
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  folder text;
begin
  if (select auth.uid()) is null then
    return null;
  end if;

  folder := (storage.foldername(object_name))[1];
  if folder is null
     or folder !~* '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$' then
    return null;
  end if;

  return folder::uuid;
exception
  when others then
    return null;
end;
$$;

create or replace function private.can_delete_album_object(object_name text)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select
    private.is_album_owner(private.album_id_from_storage_name(object_name))
    or exists (
      select 1
      from public.photos as photo
      where photo.storage_path = object_name
        and photo.uploaded_by = (select auth.uid())
    );
$$;

create or replace function private.set_updated_at()
returns trigger
language plpgsql
security invoker
set search_path = ''
as $$
begin
  new.updated_at = now();
  return new;
end;
$$;

create or replace function private.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  chosen_name text;
begin
  chosen_name := nullif(trim(new.raw_user_meta_data ->> 'display_name'), '');
  if chosen_name is null then
    chosen_name := nullif(split_part(coalesce(new.email, ''), '@', 1), '');
  end if;
  if chosen_name is null or char_length(chosen_name) = 0 then
    chosen_name := 'Friend';
  end if;

  insert into public.profiles (id, display_name)
  values (new.id, left(chosen_name, 40))
  on conflict (id) do nothing;

  return new;
end;
$$;

create or replace function private.photos_path_must_match_album()
returns trigger
language plpgsql
security invoker
set search_path = ''
as $$
begin
  if new.storage_path not in (
    new.album_id::text || '/' || new.id::text || '.jpg',
    new.album_id::text || '/' || new.id::text || '.jpeg',
    new.album_id::text || '/' || new.id::text || '.png',
    new.album_id::text || '/' || new.id::text || '.webp'
  ) then
    raise exception 'storage path must stay inside the album folder';
  end if;
  return new;
end;
$$;

create trigger frames_set_updated_at
  before update on public.frames
  for each row execute function private.set_updated_at();

create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function private.handle_new_user();

create trigger photos_check_storage_path
  before insert or update on public.photos
  for each row execute function private.photos_path_must_match_album();

revoke all on function private.is_album_member(uuid) from public;
revoke all on function private.is_album_owner(uuid) from public;
revoke all on function private.album_id_from_storage_name(text) from public;
revoke all on function private.can_delete_album_object(text) from public;
revoke all on function private.set_updated_at() from public;
revoke all on function private.handle_new_user() from public;
revoke all on function private.photos_path_must_match_album() from public;

grant execute on function private.is_album_member(uuid) to authenticated;
grant execute on function private.is_album_owner(uuid) to authenticated;
grant execute on function private.album_id_from_storage_name(text) to authenticated;
grant execute on function private.can_delete_album_object(text) to authenticated;
grant execute on function private.set_updated_at() to authenticated;
grant execute on function private.photos_path_must_match_album() to authenticated;

-- ---------------------------------------------------------------------------
-- Album create / join. security definer so a PIN lookup does not require
-- a policy that would let anyone read every album.
-- ---------------------------------------------------------------------------

create or replace function public.create_album(p_name text)
returns public.albums
language plpgsql
security definer
set search_path = ''
as $$
declare
  alphabet constant text := 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
  new_pin text;
  attempt integer := 0;
  slot integer;
  created public.albums;
begin
  if (select auth.uid()) is null then
    raise exception 'not authenticated' using errcode = '28000';
  end if;

  if p_name is null
     or char_length(trim(p_name)) < 1
     or char_length(trim(p_name)) > 60 then
    raise exception 'album name must be 1 to 60 characters';
  end if;

  loop
    attempt := attempt + 1;
    if attempt > 8 then
      raise exception 'could not create a PIN';
    end if;

    new_pin := '';
    for slot in 1..6 loop
      new_pin := new_pin || substr(
        alphabet,
        1 + floor(random() * length(alphabet))::integer,
        1
      );
    end loop;

    begin
      insert into public.albums (name, owner_id, pin)
      values (trim(p_name), (select auth.uid()), new_pin)
      returning * into created;
      exit;
    exception
      when unique_violation then
        null;
    end;
  end loop;

  insert into public.album_members (album_id, user_id, role)
  values (created.id, (select auth.uid()), 'owner');

  return created;
end;
$$;

create or replace function public.join_album(p_pin text)
returns public.albums
language plpgsql
security definer
set search_path = ''
as $$
declare
  normalized text := upper(regexp_replace(coalesce(p_pin, ''), '[^A-Za-z0-9]', '', 'g'));
  album_row public.albums;
begin
  if (select auth.uid()) is null then
    raise exception 'not authenticated' using errcode = '28000';
  end if;

  select *
  into album_row
  from public.albums as album
  where album.pin = normalized;

  if not found then
    raise exception 'album not found' using errcode = 'P0002';
  end if;

  insert into public.album_members (album_id, user_id, role)
  values (album_row.id, (select auth.uid()), 'member')
  on conflict (album_id, user_id) do nothing;

  return album_row;
end;
$$;

revoke all on function public.create_album(text) from public;
revoke all on function public.join_album(text) from public;
grant execute on function public.create_album(text) to authenticated;
grant execute on function public.join_album(text) to authenticated;

-- ---------------------------------------------------------------------------
-- Data API grants. New Supabase projects do not expose tables until granted.
-- RLS still decides which rows are visible.
-- ---------------------------------------------------------------------------

grant usage on schema public to authenticated;

grant select, update on public.profiles to authenticated;
grant select, update, delete on public.albums to authenticated;
grant select, delete on public.album_members to authenticated;
grant select, insert, delete on public.photos to authenticated;
grant select, insert, update, delete on public.frames to authenticated;

grant select, insert, update, delete on public.profiles to service_role;
grant select, insert, update, delete on public.albums to service_role;
grant select, insert, update, delete on public.album_members to service_role;
grant select, insert, update, delete on public.photos to service_role;
grant select, insert, update, delete on public.frames to service_role;

alter table public.profiles enable row level security;
alter table public.albums enable row level security;
alter table public.album_members enable row level security;
alter table public.photos enable row level security;
alter table public.frames enable row level security;

create policy profiles_select
  on public.profiles
  for select
  to authenticated
  using (
    id = (select auth.uid())
    or exists (
      select 1
      from public.album_members as mine
      join public.album_members as theirs
        on theirs.album_id = mine.album_id
      where mine.user_id = (select auth.uid())
        and theirs.user_id = profiles.id
    )
  );

create policy profiles_update
  on public.profiles
  for update
  to authenticated
  using (id = (select auth.uid()))
  with check (id = (select auth.uid()));

create policy albums_select
  on public.albums
  for select
  to authenticated
  using ((select private.is_album_member(id)));

create policy albums_update
  on public.albums
  for update
  to authenticated
  using ((select private.is_album_owner(id)))
  with check (
    (select private.is_album_owner(id))
    and owner_id = (select auth.uid())
  );

create policy albums_delete
  on public.albums
  for delete
  to authenticated
  using ((select private.is_album_owner(id)));

create policy album_members_select
  on public.album_members
  for select
  to authenticated
  using ((select private.is_album_member(album_id)));

create policy album_members_delete
  on public.album_members
  for delete
  to authenticated
  using (
    (
      user_id = (select auth.uid())
      and role <> 'owner'
    )
    or (
      (select private.is_album_owner(album_id))
      and user_id <> (select auth.uid())
    )
  );

create policy photos_select
  on public.photos
  for select
  to authenticated
  using ((select private.is_album_member(album_id)));

create policy photos_insert
  on public.photos
  for insert
  to authenticated
  with check (
    uploaded_by = (select auth.uid())
    and (select private.is_album_member(album_id))
  );

create policy photos_delete
  on public.photos
  for delete
  to authenticated
  using (
    uploaded_by = (select auth.uid())
    or (select private.is_album_owner(album_id))
  );

create policy frames_select
  on public.frames
  for select
  to authenticated
  using (user_id = (select auth.uid()));

create policy frames_insert
  on public.frames
  for insert
  to authenticated
  with check (
    user_id = (select auth.uid())
    and (
      album_id is null
      or (select private.is_album_member(album_id))
    )
  );

create policy frames_update
  on public.frames
  for update
  to authenticated
  using (user_id = (select auth.uid()))
  with check (
    user_id = (select auth.uid())
    and (
      album_id is null
      or (select private.is_album_member(album_id))
    )
  );

create policy frames_delete
  on public.frames
  for delete
  to authenticated
  using (user_id = (select auth.uid()));

-- ---------------------------------------------------------------------------
-- Storage. Private bucket. Path is {album_id}/{photo_id}.jpg
-- ---------------------------------------------------------------------------

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values (
  'album-photos',
  'album-photos',
  false,
  10485760,
  array['image/jpeg', 'image/png', 'image/webp']
)
on conflict (id) do update
set
  public = excluded.public,
  file_size_limit = excluded.file_size_limit,
  allowed_mime_types = excluded.allowed_mime_types;

drop policy if exists album_photos_read on storage.objects;
drop policy if exists album_photos_insert on storage.objects;
drop policy if exists album_photos_delete on storage.objects;

create policy album_photos_read
  on storage.objects
  for select
  to authenticated
  using (
    bucket_id = 'album-photos'
    and (select private.is_album_member(private.album_id_from_storage_name(name)))
  );

create policy album_photos_insert
  on storage.objects
  for insert
  to authenticated
  with check (
    bucket_id = 'album-photos'
    and (select private.is_album_member(private.album_id_from_storage_name(name)))
  );

create policy album_photos_delete
  on storage.objects
  for delete
  to authenticated
  using (
    bucket_id = 'album-photos'
    and (select private.can_delete_album_object(name))
  );

-- ---------------------------------------------------------------------------
-- Realtime. Frames subscribe to inserts and deletes on photos.
-- ---------------------------------------------------------------------------

do $$
begin
  if not exists (
    select 1
    from pg_publication_tables
    where pubname = 'supabase_realtime'
      and schemaname = 'public'
      and tablename = 'photos'
  ) then
    alter publication supabase_realtime add table public.photos;
  end if;
end $$;
