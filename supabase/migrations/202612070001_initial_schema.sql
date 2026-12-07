-- AUREVANT initial PostgreSQL schema.
-- This migration creates the data foundation only. It does not enable bidding,
-- payment collection, authentication flows, or public write access.

create extension if not exists pgcrypto;

create table public.auctions (
  id uuid primary key default gen_random_uuid(),
  slug text not null unique,
  title text not null,
  status text not null default 'prelaunch'
    check (status in ('prelaunch','scheduled','live','paused','closed')),
  ledger_currency char(3) not null default 'USD' check (ledger_currency = 'USD'),
  opening_bid_usd_cents bigint,
  opening_bid_inr_paise bigint not null default 1000000,
  active_fx_rate_id uuid,
  launch_fx_rate_id uuid,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table public.fx_rates (
  id uuid primary key default gen_random_uuid(),
  base_currency char(3) not null default 'USD' check (base_currency = 'USD'),
  quote_currency char(3) not null default 'INR' check (quote_currency = 'INR'),
  inr_per_usd numeric(18,8) not null check (inr_per_usd > 0),
  source_name text not null,
  source_reference text,
  effective_at timestamptz not null,
  recorded_at timestamptz not null default now(),
  is_launch_reference boolean not null default false
);

alter table public.auctions
  add constraint auctions_active_fx_rate_fk
  foreign key (active_fx_rate_id) references public.fx_rates(id);
alter table public.auctions
  add constraint auctions_launch_fx_rate_fk
  foreign key (launch_fx_rate_id) references public.fx_rates(id);

create table public.brands (
  id uuid primary key default gen_random_uuid(),
  slug text not null unique,
  display_name text not null,
  legal_name text,
  official_website text,
  category text,
  country_code char(2),
  logo_storage_path text,
  verification_status text not null default 'pending'
    check (verification_status in ('pending','verified','rejected','suspended')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table public.advertiser_members (
  brand_id uuid not null references public.brands(id) on delete cascade,
  user_id uuid not null references auth.users(id) on delete cascade,
  member_role text not null default 'owner'
    check (member_role in ('owner','manager','viewer')),
  created_at timestamptz not null default now(),
  primary key (brand_id, user_id)
);

create table public.bids (
  id uuid primary key default gen_random_uuid(),
  auction_id uuid not null references public.auctions(id),
  brand_id uuid not null references public.brands(id),
  amount_usd_cents bigint not null check (amount_usd_cents > 0),
  display_amount_inr_paise bigint not null check (display_amount_inr_paise > 0),
  fx_rate_id uuid not null references public.fx_rates(id),
  status text not null default 'accepted'
    check (status in ('accepted','voided')),
  accepted_at timestamptz not null default now(),
  accepted_by uuid references auth.users(id),
  idempotency_key text not null,
  unique (auction_id, idempotency_key)
);

create index bids_auction_amount_idx
  on public.bids (auction_id, amount_usd_cents desc, accepted_at asc)
  where status = 'accepted';
create index bids_brand_history_idx
  on public.bids (brand_id, accepted_at desc);

create table public.campaigns (
  id uuid primary key default gen_random_uuid(),
  auction_id uuid not null references public.auctions(id),
  brand_id uuid not null references public.brands(id),
  winning_bid_id uuid references public.bids(id),
  campaign_status text not null default 'pending_terms'
    check (campaign_status in ('pending_terms','awaiting_payment','active','completed','cancelled','disputed')),
  starts_at timestamptz,
  ends_at timestamptz,
  created_at timestamptz not null default now()
);

create table public.payments (
  id uuid primary key default gen_random_uuid(),
  campaign_id uuid not null references public.campaigns(id),
  brand_id uuid not null references public.brands(id),
  provider text not null,
  provider_order_id text unique,
  provider_payment_id text unique,
  amount_usd_cents bigint not null check (amount_usd_cents > 0),
  charged_currency char(3) not null,
  charged_amount_minor bigint not null check (charged_amount_minor > 0),
  fx_rate_id uuid references public.fx_rates(id),
  payment_status text not null default 'created'
    check (payment_status in ('created','pending','succeeded','failed','refunded','disputed','chargeback')),
  verified_at timestamptz,
  refunded_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index payments_verified_brand_idx
  on public.payments (brand_id, verified_at desc)
  where payment_status = 'succeeded' and verified_at is not null and refunded_at is null;

create table public.activity_events (
  id bigint generated always as identity primary key,
  auction_id uuid references public.auctions(id),
  brand_id uuid references public.brands(id),
  event_type text not null
    check (event_type in ('brand_verified','bid_accepted','campaign_activated','payment_verified','campaign_completed')),
  public_summary text not null,
  source_record_id uuid,
  occurred_at timestamptz not null default now()
);

create index activity_events_public_feed_idx
  on public.activity_events (occurred_at desc);

-- Current bid per brand. The ranking is based on each brand's latest accepted bid.
create view public.brand_current_bids as
select distinct on (b.auction_id, b.brand_id)
  b.auction_id,
  b.brand_id,
  b.id as bid_id,
  b.amount_usd_cents,
  b.display_amount_inr_paise,
  b.fx_rate_id,
  b.accepted_at
from public.bids b
where b.status = 'accepted'
order by b.auction_id, b.brand_id, b.amount_usd_cents desc, b.accepted_at desc;

-- Only verified, successful, non-refunded payments contribute to paid totals.
create view public.lifetime_verified_paid as
select
  p.brand_id,
  sum(p.amount_usd_cents)::bigint as total_paid_usd_cents,
  count(*)::bigint as verified_payment_count,
  max(p.verified_at) as last_verified_payment_at
from public.payments p
where p.payment_status = 'succeeded'
  and p.verified_at is not null
  and p.refunded_at is null
group by p.brand_id;

-- Lock down all base tables. Server-side service credentials only until
-- explicit least-privilege RLS policies and audited RPCs are implemented.
alter table public.auctions enable row level security;
alter table public.fx_rates enable row level security;
alter table public.brands enable row level security;
alter table public.advertiser_members enable row level security;
alter table public.bids enable row level security;
alter table public.campaigns enable row level security;
alter table public.payments enable row level security;
alter table public.activity_events enable row level security;

revoke all on all tables in schema public from anon, authenticated;
revoke all on all sequences in schema public from anon, authenticated;

