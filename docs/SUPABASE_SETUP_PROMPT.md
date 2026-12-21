# Prompt for the Claude browser extension: set up Supabase by hand, step by step

Copy everything inside the block below into the Claude browser extension while you are on the Supabase dashboard and already signed in.

````
You are helping me set up a small Supabase backend for a personal study app. I am watching the browser. Work like a careful person using the dashboard, not like a bot.

HOW TO BEHAVE
- Go slowly. Do ONE step, then take a screenshot and tell me in one line what you see before doing the next step.
- Navigate only by clicking through the Supabase dashboard (sidebar, tabs, buttons). Do NOT type or jump to URLs, do not open links from search results, docs or ads, and do not open new sites. The only page you may start from is the Supabase dashboard I already have open.
- If a page does not look like what a step expects, stop and describe it. Do not guess and do not try workarounds.
- Never create anything that costs money. If any screen mentions a paid plan, upgrade, add-on or billing, stop and ask me.
- Never delete, reset or overwrite an existing project, table or user. If something with the same name already exists, stop and ask.
- Never reveal, copy or read aloud the "service_role" key, the database password, or any JWT secret. Only the Project URL and the "anon public" key are needed, and I will copy them myself.
- Do not enter any password or personal detail for me. If a login or confirmation screen appears, stop and tell me.
- Ask me before each of the CHECKPOINT items below.

GOAL
One table that stores one row per signed-in user (their progress as JSON), protected so each person can read and write only their own row. Sign-in with email + password through Supabase Auth (Supabase hashes passwords; I do not store passwords in my own table).

STEPS
1. Project. In the dashboard, look at my project list. CHECKPOINT: ask me whether to use an existing project or create a new one named "my-preparation". If new: choose the Free plan, pick the region closest to India, let me type the database password myself, and wait until the project finishes setting up.
2. Open the SQL Editor (left sidebar). Click "New query". Paste the SQL below exactly, then click Run. Tell me the result message.

   -- SQL start
   create table if not exists public.user_progress (
     user_id      uuid primary key references auth.users (id) on delete cascade,
     display_name text,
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
   create or replace function public.touch_updated_at() returns trigger language plpgsql as $$
   begin new.updated_at = now(); return new; end $$;
   drop trigger if exists user_progress_touch on public.user_progress;
   create trigger user_progress_touch before update on public.user_progress
     for each row execute function public.touch_updated_at();
   revoke all on public.user_progress from anon;
   grant select, insert, update, delete on public.user_progress to authenticated;
   -- SQL end

   If the editor warns about "destructive operations" it is only the "drop policy if exists" lines. CHECKPOINT: tell me about the warning and wait for my OK before confirming.
3. Verify. Open "Table Editor" in the sidebar. Confirm a table called user_progress exists with columns user_id, display_name, state, updated_at, and that it shows RLS enabled (a shield or "RLS enabled" label). Open "Authentication" > "Policies" and confirm four policies exist for user_progress. Report what you see.
4. Email sign-in. Open "Authentication" > "Sign In / Providers" (the label may be "Providers"). Confirm Email is enabled. CHECKPOINT: ask me whether I want "Confirm email" turned on. Explain: ON = safer, I must click a confirmation mail once per account; OFF = easier for a personal app. Apply only my answer.
5. URL settings. Open "Authentication" > "URL Configuration". CHECKPOINT: ask me for the address where the app will run (for example my GitHub Pages address, or http://localhost:5173 while testing). Put it in "Site URL" and also add it under "Redirect URLs". Do not add wildcards unless I ask.
6. Keys. Open "Project Settings" > "API" (or "Data API" / "API Keys"). Show me the Project URL and the "anon" / "publishable" key on screen so I can copy them myself. Do NOT read out or click to reveal the service_role / secret key. Tell me which two values to copy.
7. Final check. Summarise in a short list: table created, RLS on, four policies, email sign-in on, confirm-email choice, site URL set. Mention anything that looked different from the steps.

If something fails, stop at that step, tell me the exact message, and wait. Do not retry in a loop.
````

## What to do with the result

In the app open Settings > Cloud sync, paste the Project URL and the anon (publishable) key, then create an account with your email and a password. On your other device paste the same two values and sign in. The anon key is designed to be public: it only works through the row-level-security rules above.
