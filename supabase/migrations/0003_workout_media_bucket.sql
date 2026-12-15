-- 0003: private storage bucket for workout photos (applied to project juhmdedbgtgfrqfyhrvi)
-- Files are stored under "<user_id>/<file name>"; each user can only touch their own folder.

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('workout-media', 'workout-media', false, 10485760, array['image/jpeg','image/png','image/webp','image/heic'])
on conflict (id) do nothing;

create policy "workout-media: users read own files" on storage.objects
  for select to authenticated
  using (bucket_id = 'workout-media' and (storage.foldername(name))[1] = (select auth.uid())::text);

create policy "workout-media: users upload own files" on storage.objects
  for insert to authenticated
  with check (bucket_id = 'workout-media' and (storage.foldername(name))[1] = (select auth.uid())::text);

create policy "workout-media: users update own files" on storage.objects
  for update to authenticated
  using (bucket_id = 'workout-media' and (storage.foldername(name))[1] = (select auth.uid())::text)
  with check (bucket_id = 'workout-media' and (storage.foldername(name))[1] = (select auth.uid())::text);

create policy "workout-media: users delete own files" on storage.objects
  for delete to authenticated
  using (bucket_id = 'workout-media' and (storage.foldername(name))[1] = (select auth.uid())::text);
