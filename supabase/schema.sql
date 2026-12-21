-- NTPC: Swipe to Master: minimal cloud sync.
-- One row per signed-in user. Passwords are NOT stored here: Supabase Auth keeps a salted hash in auth.users.
-- The app stays local-first; this table only mirrors the learner's progress so phone and laptop agree.

create table if not exists public.user_progress (
  user_id      uuid primary key references auth.users (id) on delete cascade,
  display_name text,
  -- weak/strong concepts, read/unread cards, attempts (trimmed), schedule, bookmarks, settings
  state        jsonb not null default '{}'::jsonb,
  updated_at   timestamptz not null default now()
);

alter table public.user_progress enable row level security;

drop policy if exists "own row: select" on public.user_progress;
drop policy if exists "own row: insert" on public.user_progress;
drop policy if exists "own row: update" on public.user_progress;
drop policy if exists "own row: delete" on public.user_progress;

create policy "own row: select" on public.user_progress for select using (auth.uid() = user_id);
create policy "own row: insert" on public.user_progress for insert with check (auth.uid() = user_id);
create policy "own row: update" on public.user_progress for update using (auth.uid() = user_id) with check (auth.uid() = user_id);
create policy "own row: delete" on public.user_progress for delete using (auth.uid() = user_id);

-- Keep updated_at honest even if a client forgets to send it.
create or replace function public.touch_updated_at() returns trigger language plpgsql as $$
begin new.updated_at = now(); return new; end $$;

drop trigger if exists user_progress_touch on public.user_progress;
create trigger user_progress_touch before update on public.user_progress
  for each row execute function public.touch_updated_at();

-- Anonymous visitors get nothing; signed-in users only reach their own row through the policies above.
revoke all on public.user_progress from anon;
grant select, insert, update, delete on public.user_progress to authenticated;
