alter table public.cr_businesses
  add column if not exists cover_url text,
  add column if not exists contact_phone text;

alter table public.cr_business_products
  add column if not exists category text not null default 'General';

create index if not exists cr_business_products_category_idx
  on public.cr_business_products (category);
