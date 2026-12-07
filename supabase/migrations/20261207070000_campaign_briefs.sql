-- AUREVANT campaign planning workspace (non-payment feature)
-- RLS protects all advertiser campaign briefs by signed-in ownership.
create table if not exists public.campaign_briefs (
  id uuid primary key default gen_random_uuid(),
  brand_id uuid not null references public.brands(id) on delete cascade,
  created_by uuid not null references auth.users(id) on delete cascade,
  title text not null check (char_length(btrim(title)) between 3 and 120),
  objective text not null check (objective in ('brand_awareness','product_launch','lead_generation','website_traffic','community_growth')),
  target_audience text not null default '' check (char_length(target_audience) <= 500),
  key_message text not null default '' check (char_length(key_message) <= 1000),
  campaign_notes text not null default '' check (char_length(campaign_notes) <= 5000),
  status text not null default 'draft' check (status in ('draft','submitted_for_review','approved','archived')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
alter table public.campaign_briefs enable row level security;
create index if not exists campaign_briefs_brand_updated_idx on public.campaign_briefs(brand_id, updated_at desc);
create index if not exists campaign_briefs_creator_idx on public.campaign_briefs(created_by);
create policy advertiser_read_own_memberships on public.advertiser_members for select to authenticated using (user_id = (select auth.uid()));
create policy advertiser_read_own_campaign_briefs on public.campaign_briefs for select to authenticated using (created_by = (select auth.uid()) and exists (select 1 from public.advertiser_members m where m.brand_id = campaign_briefs.brand_id and m.user_id = (select auth.uid())));
create policy advertiser_create_own_campaign_briefs on public.campaign_briefs for insert to authenticated with check (created_by = (select auth.uid()) and status in ('draft','submitted_for_review') and exists (select 1 from public.advertiser_members m where m.brand_id = campaign_briefs.brand_id and m.user_id = (select auth.uid())));
create policy advertiser_update_own_campaign_briefs on public.campaign_briefs for update to authenticated using (created_by = (select auth.uid()) and status in ('draft','submitted_for_review') and exists (select 1 from public.advertiser_members m where m.brand_id = campaign_briefs.brand_id and m.user_id = (select auth.uid()))) with check (created_by = (select auth.uid()) and status in ('draft','submitted_for_review') and exists (select 1 from public.advertiser_members m where m.brand_id = campaign_briefs.brand_id and m.user_id = (select auth.uid())));
grant select, insert, update on public.campaign_briefs to authenticated;
grant select on public.advertiser_members to authenticated;
