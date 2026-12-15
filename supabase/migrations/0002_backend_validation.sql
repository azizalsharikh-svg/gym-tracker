-- 0002: backend validation (already applied to project juhmdedbgtgfrqfyhrvi)
-- Validation lives in the database, so it applies to every client, not only the web app.

-- 1) Exercises: trimmed name, length limit, case-insensitive uniqueness per user
alter table public.exercises drop constraint if exists exercises_user_id_name_key;
alter table public.exercises drop constraint if exists exercises_name_check;
alter table public.exercises
  add constraint exercises_name_length check (char_length(btrim(name)) between 1 and 80);
create unique index if not exists exercises_user_name_ci_uidx
  on public.exercises (user_id, lower(btrim(name)));

-- 2) Workouts: length limits
alter table public.workouts
  add constraint workouts_title_length check (title is null or char_length(title) <= 100),
  add constraint workouts_notes_length check (notes is null or char_length(notes) <= 2000);

-- 3) Sets: value ranges and one set number per exercise inside a workout
alter table public.sets
  add constraint sets_reps_range check (reps between 1 and 1000),
  add constraint sets_weight_range check (weight is null or weight between 0 and 1000),
  add constraint sets_number_unique unique (workout_id, exercise_id, set_number);

-- 4) Trigger functions
create or replace function public.validate_exercise()
returns trigger language plpgsql set search_path = '' as $$
begin
  new.name := btrim(new.name);
  return new;
end $$;

create or replace function public.validate_workout()
returns trigger language plpgsql set search_path = '' as $$
begin
  if new.title is not null then
    new.title := nullif(btrim(new.title), '');
  end if;
  if new.date < date '2000-01-01' then
    raise exception 'workout date is too old' using errcode = '22023';
  end if;
  if new.date > current_date + 1 then   -- +1 day allows for timezone differences
    raise exception 'workout date cannot be in the future' using errcode = '22023';
  end if;
  return new;
end $$;

create or replace function public.validate_set()
returns trigger language plpgsql set search_path = '' as $$
declare
  workout_owner uuid;
  exercise_owner uuid;
begin
  -- The workout and exercise must both belong to the same user as the set.
  select w.user_id into workout_owner from public.workouts w where w.id = new.workout_id;
  select e.user_id into exercise_owner from public.exercises e where e.id = new.exercise_id;
  if workout_owner is distinct from new.user_id or exercise_owner is distinct from new.user_id then
    raise exception 'workout and exercise must belong to the current user' using errcode = '42501';
  end if;

  if tg_op = 'INSERT' then
    -- The server decides the set number; any value sent by the client is ignored.
    select coalesce(max(s.set_number), 0) + 1 into new.set_number
    from public.sets s
    where s.workout_id = new.workout_id and s.exercise_id = new.exercise_id;
  else
    new.set_number := old.set_number;
    new.workout_id := old.workout_id;
    new.exercise_id := old.exercise_id;
  end if;
  return new;
end $$;

drop trigger if exists exercises_validate on public.exercises;
create trigger exercises_validate before insert or update on public.exercises
  for each row execute function public.validate_exercise();

drop trigger if exists workouts_validate on public.workouts;
create trigger workouts_validate before insert or update on public.workouts
  for each row execute function public.validate_workout();

drop trigger if exists sets_validate on public.sets;
create trigger sets_validate before insert or update on public.sets
  for each row execute function public.validate_set();
