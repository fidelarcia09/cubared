-- CubaRed: remove recursive chat RLS checks and add user presence.
alter table public.cr_profiles
  add column if not exists is_online boolean not null default false,
  add column if not exists last_seen_at timestamptz;

grant update(is_online,last_seen_at) on public.cr_profiles to authenticated;

create or replace function private.cr_is_conversation_member(target_conversation uuid)
returns boolean language sql stable security definer set search_path = ''
as $$
  select exists (
    select 1 from public.cr_conversation_members m
    where m.conversation_id = target_conversation
      and m.user_id = (select auth.uid())
  );
$$;

create or replace function private.cr_is_conversation_creator(target_conversation uuid)
returns boolean language sql stable security definer set search_path = ''
as $$
  select exists (
    select 1 from public.cr_conversations c
    where c.id = target_conversation
      and c.created_by = (select auth.uid())
  );
$$;

revoke all on function private.cr_is_conversation_member(uuid) from public, anon;
revoke all on function private.cr_is_conversation_creator(uuid) from public, anon;
grant usage on schema private to authenticated;
grant execute on function private.cr_is_conversation_member(uuid) to authenticated;
grant execute on function private.cr_is_conversation_creator(uuid) to authenticated;

drop policy if exists cr_conversations_read on public.cr_conversations;
create policy cr_conversations_read on public.cr_conversations
for select to authenticated using (private.cr_is_conversation_member(id));

drop policy if exists cr_members_read on public.cr_conversation_members;
create policy cr_members_read on public.cr_conversation_members
for select to authenticated using (
  user_id = (select auth.uid())
  or private.cr_is_conversation_member(conversation_id)
  or private.cr_is_conversation_creator(conversation_id)
);

drop policy if exists cr_members_insert on public.cr_conversation_members;
create policy cr_members_insert on public.cr_conversation_members
for insert to authenticated with check (
  user_id = (select auth.uid())
  or private.cr_is_conversation_creator(conversation_id)
);

drop policy if exists cr_messages_read on public.cr_messages;
create policy cr_messages_read on public.cr_messages
for select to authenticated using (private.cr_is_conversation_member(conversation_id));

drop policy if exists cr_messages_insert on public.cr_messages;
create policy cr_messages_insert on public.cr_messages
for insert to authenticated with check (
  sender_id = (select auth.uid())
  and private.cr_is_conversation_member(conversation_id)
);
