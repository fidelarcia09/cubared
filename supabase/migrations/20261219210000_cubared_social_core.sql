-- CubaRed social Android schema. Existing legacy stores/plans/notifications tables are intentionally untouched.
create schema if not exists private;
create table if not exists public.cr_profiles (
 user_id uuid primary key references auth.users(id) on delete cascade,
 full_name text not null default '', province text not null default '', municipality text not null default '',
 avatar_url text, eligibility_status text not null default 'pending' check(eligibility_status in ('pending','approved','rejected')),
 is_suspended boolean not null default false, created_at timestamptz not null default now(), updated_at timestamptz not null default now()
);
create table if not exists public.cr_posts (
 id uuid primary key default gen_random_uuid(), author_id uuid not null references public.cr_profiles(user_id) on delete cascade,
 body text not null check(char_length(trim(body)) between 1 and 3000), image_url text, created_at timestamptz not null default now()
);
create table if not exists public.cr_post_likes (
 post_id uuid not null references public.cr_posts(id) on delete cascade, user_id uuid not null references public.cr_profiles(user_id) on delete cascade,
 created_at timestamptz not null default now(), primary key(post_id,user_id)
);
create table if not exists public.cr_businesses (
 id uuid primary key default gen_random_uuid(), owner_id uuid not null unique references public.cr_profiles(user_id) on delete cascade,
 name text not null check(char_length(trim(name)) between 2 and 80), description text not null default '', category text not null default 'General',
 province text not null default '', municipality text not null default '', logo_url text,
 plan_id text not null default 'basic' check(plan_id in ('basic','premium')),
 status text not null default 'active' check(status in ('active','suspended')), created_at timestamptz not null default now()
);
create table if not exists public.cr_business_products (
 id uuid primary key default gen_random_uuid(), business_id uuid not null references public.cr_businesses(id) on delete cascade,
 owner_id uuid not null references public.cr_profiles(user_id) on delete cascade,
 name text not null check(char_length(trim(name)) between 1 and 100), description text not null default '',
 price numeric(12,2) not null default 0 check(price>=0), image_url text, created_at timestamptz not null default now()
);
create table if not exists public.cr_marketplace_products (
 id uuid primary key default gen_random_uuid(), owner_id uuid not null references public.cr_profiles(user_id) on delete cascade,
 business_id uuid references public.cr_businesses(id) on delete set null,
 name text not null check(char_length(trim(name)) between 1 and 100), description text not null default '',
 price numeric(12,2) not null default 0 check(price>=0), image_url text,
 status text not null default 'active' check(status in ('active','sold','hidden')), created_at timestamptz not null default now()
);
create table if not exists public.cr_conversations (
 id uuid primary key default gen_random_uuid(), created_by uuid not null references public.cr_profiles(user_id) on delete cascade, created_at timestamptz not null default now()
);
create table if not exists public.cr_conversation_members (
 conversation_id uuid not null references public.cr_conversations(id) on delete cascade,
 user_id uuid not null references public.cr_profiles(user_id) on delete cascade, joined_at timestamptz not null default now(),
 primary key(conversation_id,user_id)
);
create table if not exists public.cr_messages (
 id uuid primary key default gen_random_uuid(), conversation_id uuid not null references public.cr_conversations(id) on delete cascade,
 sender_id uuid not null references public.cr_profiles(user_id) on delete cascade,
 body text not null check(char_length(trim(body)) between 1 and 4000), created_at timestamptz not null default now()
);
create index if not exists cr_posts_created_idx on public.cr_posts(created_at desc);
create index if not exists cr_market_products_created_idx on public.cr_marketplace_products(created_at desc) where status='active';
create index if not exists cr_business_products_business_idx on public.cr_business_products(business_id,created_at desc);
create index if not exists cr_messages_conversation_idx on public.cr_messages(conversation_id,created_at);

create or replace function private.cr_handle_new_user() returns trigger language plpgsql security definer set search_path='' as $$
begin
 insert into public.cr_profiles(user_id,full_name,eligibility_status)
 values(new.id,coalesce(new.raw_user_meta_data->>'full_name',new.raw_user_meta_data->>'name',''),
 case when new.raw_app_meta_data->>'role'='admin' then 'approved' else 'pending' end)
 on conflict(user_id) do nothing;
 return new;
end; $$;
revoke all on function private.cr_handle_new_user() from public,anon,authenticated;
drop trigger if exists cr_on_auth_user_created on auth.users;
create trigger cr_on_auth_user_created after insert on auth.users for each row execute function private.cr_handle_new_user();
insert into public.cr_profiles(user_id,full_name,eligibility_status)
select id,coalesce(raw_user_meta_data->>'full_name',raw_user_meta_data->>'name',''),
case when raw_app_meta_data->>'role'='admin' then 'approved' else 'pending' end from auth.users on conflict(user_id) do nothing;

create or replace function private.cr_limit_personal_marketplace_products() returns trigger language plpgsql set search_path='' as $$
declare business_owner uuid; product_count integer;
begin
 if new.business_id is not null then
  select id into business_owner from public.cr_businesses where id=new.business_id and owner_id=auth.uid();
  if business_owner is null or new.owner_id<>auth.uid() then raise exception 'No puedes publicar en un negocio que no administras'; end if;
 else
  if new.owner_id<>auth.uid() then raise exception 'Propietario no válido'; end if;
  select count(*) into product_count from public.cr_marketplace_products where owner_id=auth.uid() and business_id is null and status='active';
  if product_count>=3 then raise exception 'Las cuentas personales pueden publicar hasta 3 productos'; end if;
 end if;
 return new;
end; $$;
revoke all on function private.cr_limit_personal_marketplace_products() from public,anon,authenticated;
drop trigger if exists cr_marketplace_limit_before_insert on public.cr_marketplace_products;
create trigger cr_marketplace_limit_before_insert before insert on public.cr_marketplace_products for each row execute function private.cr_limit_personal_marketplace_products();

alter table public.cr_profiles enable row level security;
alter table public.cr_posts enable row level security;
alter table public.cr_post_likes enable row level security;
alter table public.cr_businesses enable row level security;
alter table public.cr_business_products enable row level security;
alter table public.cr_marketplace_products enable row level security;
alter table public.cr_conversations enable row level security;
alter table public.cr_conversation_members enable row level security;
alter table public.cr_messages enable row level security;

create policy cr_profiles_read on public.cr_profiles for select to authenticated using(user_id=auth.uid() or eligibility_status='approved' or auth.jwt()->'app_metadata'->>'role'='admin');
create policy cr_profiles_update_own on public.cr_profiles for update to authenticated using(user_id=auth.uid()) with check(user_id=auth.uid());
grant select on public.cr_profiles to authenticated;
grant update(full_name,province,municipality,avatar_url,updated_at) on public.cr_profiles to authenticated;

create policy cr_posts_read on public.cr_posts for select to authenticated using(exists(select 1 from public.cr_profiles p where p.user_id=author_id and p.eligibility_status='approved' and not p.is_suspended));
create policy cr_posts_insert on public.cr_posts for insert to authenticated with check(author_id=auth.uid() and exists(select 1 from public.cr_profiles p where p.user_id=auth.uid() and p.eligibility_status='approved' and not p.is_suspended));
create policy cr_posts_delete on public.cr_posts for delete to authenticated using(author_id=auth.uid());
grant select,insert,delete on public.cr_posts to authenticated;

create policy cr_likes_read on public.cr_post_likes for select to authenticated using(true);
create policy cr_likes_insert on public.cr_post_likes for insert to authenticated with check(user_id=auth.uid());
create policy cr_likes_delete on public.cr_post_likes for delete to authenticated using(user_id=auth.uid());
grant select,insert,delete on public.cr_post_likes to authenticated;

create policy cr_businesses_read on public.cr_businesses for select to authenticated using(status='active');
create policy cr_businesses_insert on public.cr_businesses for insert to authenticated with check(owner_id=auth.uid() and exists(select 1 from public.cr_profiles p where p.user_id=auth.uid() and p.eligibility_status='approved' and not p.is_suspended));
create policy cr_businesses_update on public.cr_businesses for update to authenticated using(owner_id=auth.uid()) with check(owner_id=auth.uid());
grant select,insert,update on public.cr_businesses to authenticated;

create policy cr_business_products_read on public.cr_business_products for select to authenticated using(exists(select 1 from public.cr_businesses b where b.id=business_id and b.status='active'));
create policy cr_business_products_insert on public.cr_business_products for insert to authenticated with check(owner_id=auth.uid() and exists(select 1 from public.cr_businesses b where b.id=business_id and b.owner_id=auth.uid()));
create policy cr_business_products_update on public.cr_business_products for update to authenticated using(owner_id=auth.uid()) with check(owner_id=auth.uid());
create policy cr_business_products_delete on public.cr_business_products for delete to authenticated using(owner_id=auth.uid());
grant select,insert,update,delete on public.cr_business_products to authenticated;

create policy cr_market_read on public.cr_marketplace_products for select to authenticated using(status='active');
create policy cr_market_insert on public.cr_marketplace_products for insert to authenticated with check(owner_id=auth.uid() and exists(select 1 from public.cr_profiles p where p.user_id=auth.uid() and p.eligibility_status='approved' and not p.is_suspended));
create policy cr_market_update on public.cr_marketplace_products for update to authenticated using(owner_id=auth.uid()) with check(owner_id=auth.uid());
create policy cr_market_delete on public.cr_marketplace_products for delete to authenticated using(owner_id=auth.uid());
grant select,insert,update,delete on public.cr_marketplace_products to authenticated;

create policy cr_conversations_read on public.cr_conversations for select to authenticated using(exists(select 1 from public.cr_conversation_members m where m.conversation_id=id and m.user_id=auth.uid()));
create policy cr_conversations_insert on public.cr_conversations for insert to authenticated with check(created_by=auth.uid());
grant select,insert on public.cr_conversations to authenticated;
create policy cr_members_read on public.cr_conversation_members for select to authenticated using(user_id=auth.uid() or exists(select 1 from public.cr_conversations c where c.id=conversation_id and c.created_by=auth.uid()));
create policy cr_members_insert on public.cr_conversation_members for insert to authenticated with check(user_id=auth.uid() or exists(select 1 from public.cr_conversations c where c.id=conversation_id and c.created_by=auth.uid()));
grant select,insert on public.cr_conversation_members to authenticated;
create policy cr_messages_read on public.cr_messages for select to authenticated using(exists(select 1 from public.cr_conversation_members m where m.conversation_id=cr_messages.conversation_id and m.user_id=auth.uid()));
create policy cr_messages_insert on public.cr_messages for insert to authenticated with check(sender_id=auth.uid() and exists(select 1 from public.cr_conversation_members m where m.conversation_id=cr_messages.conversation_id and m.user_id=auth.uid()));
grant select,insert on public.cr_messages to authenticated;
