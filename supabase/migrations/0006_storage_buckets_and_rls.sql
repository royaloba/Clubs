-- ===========================================================================
-- 0006 — Supabase Storage Buckets & Strict RLS Policies
--
-- Buckets:
--   1. club-art           (public CDN, WebP covers <= 512 KB)
--   2. club-materials     (private, club-scoped mentor uploads <= 25 MB)
--   3. submissions-photos (private, signed URLs, 90-day retention policy <= 5 MB)
--
-- Path conventions enforced by RLS:
--   club-art/<club_id>/<filename>
--   club-materials/<club_id>/<filename>
--   submissions-photos/<student_id>/<assignment_id>/<filename>
-- ===========================================================================

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values
  (
    'club-art',
    'club-art',
    true,
    524288,
    array['image/webp', 'image/png', 'image/jpeg', 'image/svg+xml']
  ),
  (
    'club-materials',
    'club-materials',
    false,
    26214400,
    array[
      'application/pdf',
      'text/plain',
      'text/markdown',
      'image/jpeg',
      'image/png',
      'image/webp',
      'audio/mpeg',
      'audio/mp4',
      'audio/ogg',
      'application/vnd.openxmlformats-officedocument.presentationml.presentation',
      'application/vnd.openxmlformats-officedocument.wordprocessingml.document'
    ]
  ),
  (
    'submissions-photos',
    'submissions-photos',
    false,
    5242880,
    array['image/jpeg', 'image/png', 'image/webp']
  )
on conflict (id) do update set
  public             = excluded.public,
  file_size_limit    = excluded.file_size_limit,
  allowed_mime_types = excluded.allowed_mime_types;

-- ------------------------------------------------------------------ club-art
drop policy if exists club_art_public_read on storage.objects;
create policy club_art_public_read on storage.objects
  for select using (bucket_id = 'club-art');

drop policy if exists club_art_mentor_write on storage.objects;
create policy club_art_mentor_write on storage.objects
  for insert to authenticated with check (
    bucket_id = 'club-art'
    and (storage.foldername(name))[1] ~* '^[0-9a-f-]{36}$'
    and public.is_club_mentor(((storage.foldername(name))[1])::uuid)
  );

drop policy if exists club_art_mentor_update on storage.objects;
create policy club_art_mentor_update on storage.objects
  for update to authenticated using (
    bucket_id = 'club-art'
    and (storage.foldername(name))[1] ~* '^[0-9a-f-]{36}$'
    and public.is_club_mentor(((storage.foldername(name))[1])::uuid)
  );

-- ------------------------------------------------------------ club-materials
drop policy if exists club_materials_member_read on storage.objects;
create policy club_materials_member_read on storage.objects
  for select to authenticated using (
    bucket_id = 'club-materials'
    and (storage.foldername(name))[1] ~* '^[0-9a-f-]{36}$'
    and (
      public.is_club_member(((storage.foldername(name))[1])::uuid)
      or public.is_club_mentor(((storage.foldername(name))[1])::uuid)
    )
  );

drop policy if exists club_materials_mentor_write on storage.objects;
create policy club_materials_mentor_write on storage.objects
  for insert to authenticated with check (
    bucket_id = 'club-materials'
    and (storage.foldername(name))[1] ~* '^[0-9a-f-]{36}$'
    and public.is_club_mentor(((storage.foldername(name))[1])::uuid)
  );

drop policy if exists club_materials_mentor_delete on storage.objects;
create policy club_materials_mentor_delete on storage.objects
  for delete to authenticated using (
    bucket_id = 'club-materials'
    and (storage.foldername(name))[1] ~* '^[0-9a-f-]{36}$'
    and public.is_club_mentor(((storage.foldername(name))[1])::uuid)
  );

-- -------------------------------------------------------- submissions-photos
-- Path format: submissions-photos/<student_id>/<assignment_id>/<file.webp>
drop policy if exists submissions_photos_read on storage.objects;
create policy submissions_photos_read on storage.objects
  for select to authenticated using (
    bucket_id = 'submissions-photos'
    and (
      (storage.foldername(name))[1] = auth.uid()::text
      or (
        (storage.foldername(name))[1] ~* '^[0-9a-f-]{36}$'
        and public.is_guardian_of(((storage.foldername(name))[1])::uuid)
      )
      or (
        (storage.foldername(name))[2] ~* '^[0-9a-f-]{36}$'
        and exists (
          select 1 from public.assignments a
          where a.id = ((storage.foldername(name))[2])::uuid
            and (
              a.created_by = auth.uid()
              or (a.club_id is not null and public.is_club_mentor(a.club_id))
              or (a.school_id is not null and public.is_school_staff(a.school_id))
            )
        )
      )
    )
  );

drop policy if exists submissions_photos_write on storage.objects;
create policy submissions_photos_write on storage.objects
  for insert to authenticated with check (
    bucket_id = 'submissions-photos'
    and (
      (storage.foldername(name))[1] = auth.uid()::text
      or (
        (storage.foldername(name))[2] ~* '^[0-9a-f-]{36}$'
        and exists (
          select 1 from public.assignments a
          where a.id = ((storage.foldername(name))[2])::uuid
            and (
              a.created_by = auth.uid()
              or (a.club_id is not null and public.is_club_mentor(a.club_id))
              or (a.school_id is not null and public.is_school_staff(a.school_id))
            )
        )
      )
    )
  );
