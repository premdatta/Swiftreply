-- ============================================================
-- SwiftReply AI Sales & Social CRM — Supabase PostgreSQL Schema
-- Run this entire file in Supabase Dashboard → SQL Editor → Run
-- ============================================================

create extension if not exists "uuid-ossp";

-- 1. Pricing Packages (Public readable, Admin editable)
create table if not exists public.pricing_packages (
  id text primary key,
  name text not null,
  badge text default 'Plan',
  price numeric(10,2) not null default 0,
  cycle text not null default 'month',
  ai_limit text not null,
  agents text not null,
  channels text not null,
  features jsonb not null default '[]'::jsonb,
  sort_order int not null default 0,
  updated_at timestamptz not null default now()
);

-- 2. Merchant Accounts (linked to Supabase Auth user optional)
create table if not exists public.merchant_accounts (
  id uuid primary key default uuid_generate_v4(),
  auth_user_id uuid references auth.users(id) on delete set null,
  business_name text not null,
  owner_name text not null,
  email text unique not null,
  role text not null default 'merchant' check (role in ('merchant','superadmin')),
  plan_id text references public.pricing_packages(id) on delete set null default 'p1',
  status text not null default 'Active' check (status in ('Active','Suspended','Trial')),
  ai_messages_used int not null default 0,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

-- 3. Leads & Pipeline
create table if not exists public.leads (
  id uuid primary key default uuid_generate_v4(),
  merchant_id uuid references public.merchant_accounts(id) on delete cascade,
  name text not null,
  phone text,
  email text,
  source text not null default 'Manual',
  status text not null default 'New' check (status in ('New','Contacted','Qualified','Closed','Lost')),
  notes text default '',
  created_at timestamptz not null default now()
);

-- 4. Unified Inbox Conversations & Messages
create table if not exists public.conversations (
  id uuid primary key default uuid_generate_v4(),
  merchant_id uuid references public.merchant_accounts(id) on delete cascade,
  lead_id uuid references public.leads(id) on delete set null,
  customer_name text not null,
  channel text not null check (channel in ('WhatsApp','Facebook','Instagram','YouTube','Messenger')),
  mode text not null default 'AI' check (mode in ('AI','Human')),
  unread_count int not null default 0,
  last_message text default '',
  updated_at timestamptz not null default now()
);

create table if not exists public.messages (
  id uuid primary key default uuid_generate_v4(),
  conversation_id uuid not null references public.conversations(id) on delete cascade,
  sender text not null check (sender in ('customer','ai','human')),
  body text not null,
  created_at timestamptz not null default now()
);

-- 5. Inventory Products
create table if not exists public.products (
  id uuid primary key default uuid_generate_v4(),
  merchant_id uuid references public.merchant_accounts(id) on delete cascade,
  name text not null,
  sku text,
  category text default 'General',
  price numeric(10,2) not null default 0,
  stock int not null default 0,
  sold int not null default 0,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

-- 6. Social Posts (FB / IG / YouTube Publishing & AI Comment Reply)
create table if not exists public.social_posts (
  id uuid primary key default uuid_generate_v4(),
  merchant_id uuid references public.merchant_accounts(id) on delete cascade,
  title text not null,
  platform text not null,
  status text not null default 'Scheduled' check (status in ('Draft','Scheduled','Published')),
  caption text default '',
  ai_comment_reply boolean not null default true,
  reach int not null default 0,
  comments_count int not null default 0,
  scheduled_for timestamptz,
  created_at timestamptz not null default now()
);

-- 7. AI Agent FAQs & Training
create table if not exists public.ai_faqs (
  id uuid primary key default uuid_generate_v4(),
  merchant_id uuid references public.merchant_accounts(id) on delete cascade,
  question text not null,
  answer text not null,
  created_at timestamptz not null default now()
);

-- 8. Payments & Subscription History (Visible to Main Admin & owning Merchant)
create table if not exists public.payments (
  id uuid primary key default uuid_generate_v4(),
  merchant_id uuid references public.merchant_accounts(id) on delete set null,
  plan_id text references public.pricing_packages(id) on delete set null,
  amount numeric(10,2) not null,
  currency text not null default 'BDT',
  gateway text not null default 'SSLCommerz',
  tran_id text unique,
  val_id text,
  status text not null default 'PENDING' check (status in ('PENDING','VALID','FAILED','CANCELLED')),
  created_at timestamptz not null default now()
);

-- 9. Tasks & Follow-ups
create table if not exists public.tasks (
  id uuid primary key default uuid_generate_v4(),
  merchant_id uuid references public.merchant_accounts(id) on delete cascade,
  title text not null,
  due_date date,
  completed boolean not null default false,
  created_at timestamptz not null default now()
);

-- 10. Realtime Sync State Snapshot (Lightweight instant sync for demo/prototype)
create table if not exists public.app_state_sync (
  id text primary key default 'global',
  payload jsonb not null,
  updated_at timestamptz not null default now()
);

-- ============================================================
-- Seed Default Pricing Packages (Matches SwiftReply UI)
-- ============================================================
insert into public.pricing_packages (id, name, badge, price, cycle, ai_limit, agents, channels, features, sort_order)
values
  ('p1', 'Free Demo', 'Try Free', 0, '7 days', '200 AI messages', '1 Human Agent', '1 Social Channel',
   '["Unified Inbox preview","Basic AI FAQ training","Up to 50 leads"]'::jsonb, 1),
  ('p2', 'Starter Plan', 'Popular', 499, 'month', '2,500 AI messages', '2 Human Agents', 'WhatsApp + Facebook',
   '["Full AI Auto-Reply","Leads & Pipeline CRM","Inventory tracking","Priority email support"]'::jsonb, 2),
  ('p3', 'Pro Business', 'Best Value', 4000, 'month', 'Unlimited AI messages', '10 Human Agents', 'All Meta Verified + YouTube',
   '["Direct FB/IG/YT Publishing","AI Comment Auto-Reply","SSLCommerz Ready Billing","Dedicated Onboarding"]'::jsonb, 3)
on conflict (id) do nothing;

-- ============================================================
-- Enable Row Level Security (RLS)
-- ============================================================
alter table public.pricing_packages enable row level security;
alter table public.merchant_accounts enable row level security;
alter table public.leads enable row level security;
alter table public.conversations enable row level security;
alter table public.messages enable row level security;
alter table public.products enable row level security;
alter table public.social_posts enable row level security;
alter table public.ai_faqs enable row level security;
alter table public.payments enable row level security;
alter table public.tasks enable row level security;
alter table public.app_state_sync enable row level security;

-- Helper: check if current authenticated user is superadmin
create or replace function public.is_superadmin()
returns boolean language sql security definer stable as $$
  select exists (
    select 1 from public.merchant_accounts
    where auth_user_id = auth.uid() and role = 'superadmin'
  );
$$;

-- Public can read pricing packages
create policy "pricing_read_all" on public.pricing_packages
  for select using (true);
create policy "pricing_admin_write" on public.pricing_packages
  for all using (public.is_superadmin()) with check (public.is_superadmin());

-- Merchants see only their own rows; Superadmin sees all
create policy "merchants_self_or_admin" on public.merchant_accounts
  for all using (auth_user_id = auth.uid() or public.is_superadmin());

create policy "leads_owner_or_admin" on public.leads
  for all using (
    merchant_id in (select id from public.merchant_accounts where auth_user_id = auth.uid())
    or public.is_superadmin()
  );

create policy "conv_owner_or_admin" on public.conversations
  for all using (
    merchant_id in (select id from public.merchant_accounts where auth_user_id = auth.uid())
    or public.is_superadmin()
  );

create policy "msg_owner_or_admin" on public.messages
  for all using (
    conversation_id in (
      select id from public.conversations
      where merchant_id in (select id from public.merchant_accounts where auth_user_id = auth.uid())
    ) or public.is_superadmin()
  );

create policy "products_owner_or_admin" on public.products
  for all using (
    merchant_id in (select id from public.merchant_accounts where auth_user_id = auth.uid())
    or public.is_superadmin()
  );

create policy "posts_owner_or_admin" on public.social_posts
  for all using (
    merchant_id in (select id from public.merchant_accounts where auth_user_id = auth.uid())
    or public.is_superadmin()
  );

create policy "faqs_owner_or_admin" on public.ai_faqs
  for all using (
    merchant_id in (select id from public.merchant_accounts where auth_user_id = auth.uid())
    or public.is_superadmin()
  );

create policy "payments_owner_or_admin" on public.payments
  for select using (
    merchant_id in (select id from public.merchant_accounts where auth_user_id = auth.uid())
    or public.is_superadmin()
  );

create policy "tasks_owner_or_admin" on public.tasks
  for all using (
    merchant_id in (select id from public.merchant_accounts where auth_user_id = auth.uid())
    or public.is_superadmin()
  );

-- Note: app_state_sync is ONLY for quick prototyping before migrating every screen to normalized table queries.
-- Lock it down in production before going live!
create policy "sync_authenticated_only" on public.app_state_sync
  for all using (auth.role() = 'authenticated' or public.is_superadmin())
  with check (auth.role() = 'authenticated' or public.is_superadmin());

-- ============================================================
-- Enable Supabase Realtime on Key Tables
-- ============================================================
alter publication supabase_realtime add table public.pricing_packages;
alter publication supabase_realtime add table public.leads;
alter publication supabase_realtime add table public.conversations;
alter publication supabase_realtime add table public.messages;
alter publication supabase_realtime add table public.products;
alter publication supabase_realtime add table public.social_posts;
alter publication supabase_realtime add table public.payments;
alter publication supabase_realtime add table public.tasks;
alter publication supabase_realtime add table public.app_state_sync;
