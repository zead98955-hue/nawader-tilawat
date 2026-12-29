-- شغّل الملف كاملاً مرة واحدة في Supabase > SQL Editor
create table public.admins (user_id uuid primary key references auth.users on delete cascade);
alter table public.admins enable row level security;

create function public.is_admin() returns boolean language sql stable security definer set search_path=public
as $$ select exists(select 1 from admins where user_id = auth.uid()) $$;

create table public.sheikhs (
  id uuid primary key default gen_random_uuid(),
  name text not null unique check (char_length(name) between 2 and 80),
  bio text check (char_length(bio) <= 300),
  is_approved boolean not null default false,
  created_by uuid default auth.uid() references auth.users on delete set null
);
create table public.recitations (
  id uuid primary key default gen_random_uuid(),
  sheikh_id uuid not null references sheikhs on delete cascade,
  title text not null check (char_length(title) between 2 and 150),
  url text not null check (url like 'https://%'),
  type text not null check (type in ('mp3','youtube','spotify')),
  storage_path text,
  is_approved boolean not null default false,
  created_by uuid default auth.uid() references auth.users on delete set null,
  created_at timestamptz not null default now()
);
create index on recitations (sheikh_id, is_approved, created_at);

alter table sheikhs enable row level security;
alter table recitations enable row level security;

create policy s_read on sheikhs for select using (is_approved or created_by = auth.uid() or is_admin());
create policy s_add on sheikhs for insert to authenticated with check (created_by = auth.uid() and (not is_approved or is_admin()));
create policy s_upd on sheikhs for update to authenticated using (is_admin());
create policy s_del on sheikhs for delete to authenticated using (is_admin());

create policy r_read on recitations for select using (is_approved or created_by = auth.uid() or is_admin());
create policy r_add on recitations for insert to authenticated with check (created_by = auth.uid() and (not is_approved or is_admin()));
create policy r_upd on recitations for update to authenticated using (is_admin());
create policy r_del on recitations for delete to authenticated using (is_admin());

insert into storage.buckets (id,name,public,file_size_limit,allowed_mime_types)
values ('audio-files','audio-files',true,52428800,array['audio/mpeg','audio/mp4','audio/x-m4a','audio/m4a'])
on conflict (id) do update set public=true, file_size_limit=excluded.file_size_limit, allowed_mime_types=excluded.allowed_mime_types;

create policy a_up on storage.objects for insert to authenticated
with check (bucket_id='audio-files' and (storage.foldername(name))[1] = auth.uid()::text);
create policy a_sel on storage.objects for select to authenticated using (bucket_id='audio-files' and public.is_admin());
create policy a_del on storage.objects for delete to authenticated using (bucket_id='audio-files' and public.is_admin());

-- بعد إنشاء حسابك من التطبيق، ضع بريدك هنا وشغّل السطر وحده:
-- insert into public.admins select id from auth.users where email = 'you@example.com';
