-- Gym Tracker schema for Supabase
-- Run this once in: Supabase Dashboard -> SQL Editor -> New query -> Run

-- Exercises (e.g. Bench Press, Squat)
create table if not exists public.exercises (
  id         uuid primary key default gen_random_uuid(),
  user_id    uuid not null default auth.uid() references auth.users(id) on delete cascade,
  name       text not null check (length(trim(name)) > 0),
  created_at timestamptz not null default now(),
  unique (user_id, name)
);

-- Workouts (one training session on a given day)
create table if not exists public.workouts (
  id         uuid primary key default gen_random_uuid(),
  user_id    uuid not null default auth.uid() references auth.users(id) on delete cascade,
  date       date not null default current_date,
  title      text,
  notes      text,
  created_at timestamptz not null default now()
);

-- Sets: each row = one set of one exercise inside a workout
create table if not exists public.sets (
  id          uuid primary key default gen_random_uuid(),
  user_id     uuid not null default auth.uid() references auth.users(id) on delete cascade,
  workout_id  uuid not null references public.workouts(id) on delete cascade,
  exercise_id uuid not null references public.exercises(id) on delete cascade,
  set_number  int  not null check (set_number > 0),
  reps        int  not null check (reps > 0),
  weight      numeric(6,2) check (weight >= 0),   -- kg, nullable (bodyweight exercises)
  created_at  timestamptz not null default now()
);

create index if not exists workouts_user_date_idx on public.workouts (user_id, date desc);
create index if not exists sets_workout_idx on public.sets (workout_id);
create index if not exists sets_exercise_idx on public.sets (exercise_id);

-- Row Level Security: every user only sees and changes their own rows
alter table public.exercises enable row level security;
alter table public.workouts  enable row level security;
alter table public.sets      enable row level security;

create policy "exercises: own rows" on public.exercises
  for all to authenticated
  using (user_id = auth.uid())
  with check (user_id = auth.uid());

create policy "workouts: own rows" on public.workouts
  for all to authenticated
  using (user_id = auth.uid())
  with check (user_id = auth.uid());

create policy "sets: own rows" on public.sets
  for all to authenticated
  using (user_id = auth.uid())
  with check (user_id = auth.uid());
