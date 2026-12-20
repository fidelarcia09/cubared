create table if not exists public.cr_friend_requests (
 id uuid primary key default gen_random_uuid(),
 sender_id uuid not null references public.cr_profiles(user_id) on delete cascade,
 receiver_id uuid not null references public.cr_profiles(user_id) on delete cascade,
 status text not null default 'pending' check(status in ('pending','accepted','declined')),
 created_at timestamptz not null default now(),
 updated_at timestamptz not null default now(),
 constraint cr_friend_requests_not_self check(sender_id<>receiver_id),
 constraint cr_friend_requests_pair_unique unique(sender_id,receiver_id)
);
create index if not exists cr_friend_requests_receiver_idx on public.cr_friend_requests(receiver_id,status,created_at desc);
alter table public.cr_friend_requests enable row level security;
drop policy if exists cr_friend_requests_read on public.cr_friend_requests;
create policy cr_friend_requests_read on public.cr_friend_requests for select to authenticated
 using(sender_id=auth.uid() or receiver_id=auth.uid());
drop policy if exists cr_friend_requests_insert on public.cr_friend_requests;
create policy cr_friend_requests_insert on public.cr_friend_requests for insert to authenticated
 with check(sender_id=auth.uid() and status='pending' and exists(select 1 from public.cr_profiles p where p.user_id=receiver_id and p.eligibility_status='approved'));
drop policy if exists cr_friend_requests_update on public.cr_friend_requests;
create policy cr_friend_requests_update on public.cr_friend_requests for update to authenticated
 using(receiver_id=auth.uid() and status='pending')
 with check(receiver_id=auth.uid() and status in ('accepted','declined'));
grant select,insert,update on public.cr_friend_requests to authenticated;
