insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('cubared-images', 'cubared-images', true, 5242880, array['image/webp'])
on conflict (id) do update set public = true, file_size_limit = 5242880, allowed_mime_types = array['image/webp'];

drop policy if exists cubared_images_upload_own on storage.objects;
create policy cubared_images_upload_own on storage.objects
for insert to authenticated
with check (
  bucket_id = 'cubared-images'
  and (storage.foldername(name))[1] = (select auth.uid())::text
);

drop policy if exists cubared_images_update_own on storage.objects;
create policy cubared_images_update_own on storage.objects
for update to authenticated
using (bucket_id = 'cubared-images' and (storage.foldername(name))[1] = (select auth.uid())::text)
with check (bucket_id = 'cubared-images' and (storage.foldername(name))[1] = (select auth.uid())::text);

drop policy if exists cubared_images_delete_own on storage.objects;
create policy cubared_images_delete_own on storage.objects
for delete to authenticated
using (bucket_id = 'cubared-images' and (storage.foldername(name))[1] = (select auth.uid())::text);

alter table public.cr_posts alter column body set default '';
alter table public.cr_posts drop constraint if exists cr_posts_body_check;
alter table public.cr_posts add constraint cr_posts_body_or_image_check
check ((char_length(trim(body)) between 1 and 3000) or (image_url is not null and char_length(trim(body)) = 0));
