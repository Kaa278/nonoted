-- ============================================================
-- NONOTED APP — SQL Schema
-- Jalankan SQL ini di Supabase SQL Editor
-- ============================================================

-- nonoted_profiles
create table if not exists nonoted_profiles (
  id text primary key,
  display_name text,
  bio text,
  avatars text,
  email text,
  password text,
  updated_at timestamptz default now()
);

-- Note: RLS needs to be relaxed for custom auth if not using Supabase Auth
alter table nonoted_profiles disable row level security;

-- ============================================================

-- nonoted_notes
create table if not exists nonoted_notes (
  id uuid primary key default gen_random_uuid(),
  user_id uuid references auth.users on delete cascade not null,
  title text,
  content text,
  is_pinned boolean not null default false,
  is_draft boolean not null default false,
  color text not null default '#FFFFFF',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

alter table nonoted_notes disable row level security;

-- Auto update updated_at
create or replace function update_updated_at_column()
returns trigger as $$
begin
  new.updated_at = now();
  return new;
end;
$$ language plpgsql;

create trigger notes_updated_at
  before update on nonoted_notes
  for each row execute procedure update_updated_at_column();

-- ============================================================

-- nonoted_tasks
create table if not exists nonoted_tasks (
  id uuid primary key default gen_random_uuid(),
  user_id uuid references auth.users on delete cascade not null,
  title text not null,
  description text,
  is_done boolean not null default false,
  repeat text not null default 'none',
  subtasks jsonb not null default '[]',
  due_date date,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

alter table nonoted_tasks disable row level security;

create trigger tasks_updated_at
  before update on nonoted_tasks
  for each row execute procedure update_updated_at_column();
