-- HomeList — Supabase Schema, RLS Security Policies & Realtime Setup
-- Paste this entire script into Supabase Dashboard -> SQL Editor -> Run.
-- Safe to run multiple times (idempotent).

-- 1. Membership table linking anonymous users to a shared secret room code
create table if not exists public.room_members (
  room_code text not null check (room_code ~ '^[A-Z0-9_-]{6,32}$'),
  user_id uuid not null default auth.uid(),
  joined_at timestamptz not null default now(),
  primary key (room_code, user_id)
);

-- 2. Shared checklist items table
create table if not exists public.home_items (
  id uuid primary key default gen_random_uuid(),
  room_code text not null check (room_code ~ '^[A-Z0-9_-]{6,32}$'),
  title text not null check (char_length(trim(title)) between 1 and 120),
  quantity text not null default '' check (char_length(quantity) <= 40),
  note text not null default '' check (char_length(note) <= 240),
  done boolean not null default false,
  created_at bigint not null default (floor(extract(epoch from now()) * 1000)::bigint),
  updated_at bigint not null default (floor(extract(epoch from now()) * 1000)::bigint),
  updated_by text not null default 'home' check (updated_by in ('home', 'outside'))
);

create index if not exists idx_home_items_room_code on public.home_items (room_code);

-- Required so Supabase Realtime sends `room_code` on UPDATE and DELETE events.
alter table public.home_items replica identity full;

-- 3. Auto-update `updated_at` using server time on every edit/tick
create or replace function public.set_home_item_updated_at()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  new.updated_at := floor(extract(epoch from now()) * 1000)::bigint;
  return new;
end;
$$;

drop trigger if exists trg_home_items_updated_at on public.home_items;
create trigger trg_home_items_updated_at
  before update on public.home_items
  for each row
  execute function public.set_home_item_updated_at();

-- 4. Enable Row Level Security (RLS)
alter table public.room_members enable row level security;
alter table public.home_items enable row level security;

-- room_members policies: each anonymous user can only see/manage their own memberships
drop policy if exists "Members read own rooms" on public.room_members;
create policy "Members read own rooms"
  on public.room_members for select
  to authenticated
  using (user_id = auth.uid());

drop policy if exists "Members join room" on public.room_members;
create policy "Members join room"
  on public.room_members for insert
  to authenticated
  with check (user_id = auth.uid() and room_code ~ '^[A-Z0-9_-]{6,32}$');

drop policy if exists "Members update own row" on public.room_members;
create policy "Members update own row"
  on public.room_members for update
  to authenticated
  using (user_id = auth.uid())
  with check (user_id = auth.uid());

drop policy if exists "Members leave room" on public.room_members;
create policy "Members leave room"
  on public.room_members for delete
  to authenticated
  using (user_id = auth.uid());

-- home_items policies: only authenticated members who joined the room code can access it
drop policy if exists "Room members select items" on public.home_items;
create policy "Room members select items"
  on public.home_items for select
  to authenticated
  using (
    exists (
      select 1 from public.room_members m
      where m.room_code = home_items.room_code
        and m.user_id = auth.uid()
    )
  );

drop policy if exists "Room members insert items" on public.home_items;
create policy "Room members insert items"
  on public.home_items for insert
  to authenticated
  with check (
    exists (
      select 1 from public.room_members m
      where m.room_code = home_items.room_code
        and m.user_id = auth.uid()
    )
  );

drop policy if exists "Room members update items" on public.home_items;
create policy "Room members update items"
  on public.home_items for update
  to authenticated
  using (
    exists (
      select 1 from public.room_members m
      where m.room_code = home_items.room_code
        and m.user_id = auth.uid()
    )
  )
  with check (
    exists (
      select 1 from public.room_members m
      where m.room_code = home_items.room_code
        and m.user_id = auth.uid()
    )
  );

drop policy if exists "Room members delete items" on public.home_items;
create policy "Room members delete items"
  on public.home_items for delete
  to authenticated
  using (
    exists (
      select 1 from public.room_members m
      where m.room_code = home_items.room_code
        and m.user_id = auth.uid()
    )
  );

-- 5. Enable Realtime replication for home_items (idempotent)
do $$
begin
  if not exists (
    select 1
    from pg_publication_tables
    where pubname = 'supabase_realtime'
      and schemaname = 'public'
      and tablename = 'home_items'
  ) then
    alter publication supabase_realtime add table public.home_items;
  end if;
end $$;
