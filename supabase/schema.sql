-- ELHAM Restaurant OS — initial multi-tenant schema
-- Run in a NEW Supabase project's SQL Editor.
-- This is a starting migration, not a complete production security review.

create extension if not exists pgcrypto;

create table public.restaurants (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  slug text not null unique,
  logo_url text,
  primary_color text not null default '#a879ff',
  is_active boolean not null default true,
  created_at timestamptz not null default now()
);

create table public.restaurant_members (
  restaurant_id uuid not null references public.restaurants(id) on delete cascade,
  user_id uuid not null references auth.users(id) on delete cascade,
  role text not null default 'owner' check (role in ('owner','manager','staff')),
  created_at timestamptz not null default now(),
  primary key (restaurant_id, user_id)
);

create table public.menu_categories (
  id uuid primary key default gen_random_uuid(),
  restaurant_id uuid not null references public.restaurants(id) on delete cascade,
  name text not null,
  sort_order integer not null default 0,
  is_active boolean not null default true
);

create table public.menu_items (
  id uuid primary key default gen_random_uuid(),
  restaurant_id uuid not null references public.restaurants(id) on delete cascade,
  category_id uuid references public.menu_categories(id) on delete set null,
  name text not null,
  description text,
  price numeric(10,2) not null check (price >= 0),
  image_url text,
  dietary_tags text[] not null default '{}',
  is_available boolean not null default true,
  created_at timestamptz not null default now()
);

create table public.customers (
  id uuid primary key default gen_random_uuid(),
  restaurant_id uuid not null references public.restaurants(id) on delete cascade,
  full_name text not null,
  email text,
  phone text,
  marketing_consent boolean not null default false,
  created_at timestamptz not null default now(),
  unique (restaurant_id, email)
);

create table public.loyalty_accounts (
  id uuid primary key default gen_random_uuid(),
  restaurant_id uuid not null references public.restaurants(id) on delete cascade,
  customer_id uuid not null references public.customers(id) on delete cascade,
  points_balance integer not null default 0 check (points_balance >= 0),
  created_at timestamptz not null default now(),
  unique (restaurant_id, customer_id)
);

create table public.loyalty_events (
  id uuid primary key default gen_random_uuid(),
  restaurant_id uuid not null references public.restaurants(id) on delete cascade,
  customer_id uuid not null references public.customers(id) on delete cascade,
  points_delta integer not null,
  reason text not null,
  created_at timestamptz not null default now()
);

create index menu_items_restaurant_idx on public.menu_items(restaurant_id);
create index customers_restaurant_idx on public.customers(restaurant_id);
create index members_user_idx on public.restaurant_members(user_id);

-- Helper checks whether the signed-in user belongs to a restaurant.
create or replace function public.is_restaurant_member(target_restaurant uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1
    from public.restaurant_members rm
    where rm.restaurant_id = target_restaurant
      and rm.user_id = (select auth.uid())
  );
$$;

revoke all on function public.is_restaurant_member(uuid) from public;
grant execute on function public.is_restaurant_member(uuid) to authenticated;

alter table public.restaurants enable row level security;
alter table public.restaurant_members enable row level security;
alter table public.menu_categories enable row level security;
alter table public.menu_items enable row level security;
alter table public.customers enable row level security;
alter table public.loyalty_accounts enable row level security;
alter table public.loyalty_events enable row level security;

-- Public can read active restaurant profiles and published menu data.
grant select on public.restaurants, public.menu_categories, public.menu_items to anon, authenticated;
create policy "Public reads active restaurants" on public.restaurants
for select to anon, authenticated using (is_active = true);
create policy "Public reads active categories" on public.menu_categories
for select to anon, authenticated using (
  is_active = true and exists (
    select 1 from public.restaurants r
    where r.id = restaurant_id and r.is_active = true
  )
);
create policy "Public reads available menu items" on public.menu_items
for select to anon, authenticated using (
  is_available = true and exists (
    select 1 from public.restaurants r
    where r.id = restaurant_id and r.is_active = true
  )
);

-- Restaurant team members can read their own membership and manage restaurant data.
grant select on public.restaurant_members to authenticated;
create policy "Members see own restaurant memberships" on public.restaurant_members
for select to authenticated using (user_id = (select auth.uid()));

grant insert, update, delete on public.menu_categories, public.menu_items to authenticated;
create policy "Members manage categories" on public.menu_categories
for all to authenticated
using (public.is_restaurant_member(restaurant_id))
with check (public.is_restaurant_member(restaurant_id));
create policy "Members manage menu items" on public.menu_items
for all to authenticated
using (public.is_restaurant_member(restaurant_id))
with check (public.is_restaurant_member(restaurant_id));

-- Customer and loyalty records are private to that restaurant's team.
grant select on public.customers, public.loyalty_accounts, public.loyalty_events to authenticated;
create policy "Members read restaurant customers" on public.customers
for select to authenticated using (public.is_restaurant_member(restaurant_id));
create policy "Members read loyalty accounts" on public.loyalty_accounts
for select to authenticated using (public.is_restaurant_member(restaurant_id));
create policy "Members read loyalty events" on public.loyalty_events
for select to authenticated using (public.is_restaurant_member(restaurant_id));

-- IMPORTANT:
-- Do not grant public insert/update access to customer or loyalty tables yet.
-- Registration, points changes, order placement and AI requests will be handled
-- by validated server-side Edge Functions in the next milestone.
-- Never put a Supabase service-role/secret key in browser code.
