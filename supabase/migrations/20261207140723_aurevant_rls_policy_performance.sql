-- AUREVANT RLS policy consolidation and query-plan optimization.
-- Applied to production Supabase as 20261207140723.
-- Keep the intended public/owner/admin access model while avoiding duplicate permissive policies.
drop policy if exists aurevant_admin_insert_activity_events on public.activity_events;
create policy aurevant_admin_insert_activity_events on public.activity_events for insert to authenticated with check ((select auth.jwt())->'app_metadata'->>'role'='admin');
drop policy if exists aurevant_admin_insert_audit_log on public.admin_audit_log;
create policy aurevant_admin_insert_audit_log on public.admin_audit_log for insert to authenticated with check (actor_user_id=(select auth.uid()) and (select auth.jwt())->'app_metadata'->>'role'='admin');
drop policy if exists aurevant_admin_read_audit_log on public.admin_audit_log;
create policy aurevant_admin_read_audit_log on public.admin_audit_log for select to authenticated using ((select auth.jwt())->'app_metadata'->>'role'='admin');
drop policy if exists aurevant_admin_update_auctions on public.auctions;
create policy aurevant_admin_update_auctions on public.auctions for update to authenticated using ((select auth.jwt())->'app_metadata'->>'role'='admin') with check ((select auth.jwt())->'app_metadata'->>'role'='admin');
drop policy if exists aurevant_admin_read_all_bids on public.bids;
drop policy if exists public_read_accepted_verified_brand_bids on public.bids;
create policy bids_public_or_admin_read on public.bids for select to anon,authenticated using (((status='accepted') and exists(select 1 from public.brands br where br.id=bids.brand_id and br.verification_status='verified')) or (select auth.jwt())->'app_metadata'->>'role'='admin');
drop policy if exists aurevant_admin_update_bid_status on public.bids;
create policy aurevant_admin_update_bid_status on public.bids for update to authenticated using ((select auth.jwt())->'app_metadata'->>'role'='admin') with check ((select auth.jwt())->'app_metadata'->>'role'='admin');
drop policy if exists aurevant_admin_read_all_brands on public.brands;
drop policy if exists public_read_verified_or_owned_brands on public.brands;
create policy brands_public_owner_or_admin_read on public.brands for select to anon,authenticated using (verification_status='verified' or exists(select 1 from public.advertiser_members am where am.brand_id=brands.id and am.user_id=(select auth.uid())) or (select auth.jwt())->'app_metadata'->>'role'='admin');
drop policy if exists aurevant_admin_update_brand_status on public.brands;
create policy aurevant_admin_update_brand_status on public.brands for update to authenticated using ((select auth.jwt())->'app_metadata'->>'role'='admin') with check ((select auth.jwt())->'app_metadata'->>'role'='admin');
drop policy if exists aurevant_admin_read_campaign_briefs on public.campaign_briefs;
drop policy if exists advertiser_read_own_campaign_briefs on public.campaign_briefs;
create policy campaign_briefs_owner_or_admin_read on public.campaign_briefs for select to authenticated using ((created_by=(select auth.uid()) and exists(select 1 from public.advertiser_members m where m.brand_id=campaign_briefs.brand_id and m.user_id=(select auth.uid()))) or (select auth.jwt())->'app_metadata'->>'role'='admin');
drop policy if exists aurevant_admin_update_campaign_briefs on public.campaign_briefs;
drop policy if exists advertiser_update_own_campaign_briefs on public.campaign_briefs;
create policy campaign_briefs_owner_or_admin_update on public.campaign_briefs for update to authenticated using (((created_by=(select auth.uid()) and status in ('draft','submitted_for_review') and exists(select 1 from public.advertiser_members m where m.brand_id=campaign_briefs.brand_id and m.user_id=(select auth.uid()))) or (select auth.jwt())->'app_metadata'->>'role'='admin')) with check (((created_by=(select auth.uid()) and status in ('draft','submitted_for_review') and exists(select 1 from public.advertiser_members m where m.brand_id=campaign_briefs.brand_id and m.user_id=(select auth.uid()))) or (select auth.jwt())->'app_metadata'->>'role'='admin'));
drop policy if exists aurevant_admin_insert_fx_rates on public.fx_rates;
create policy aurevant_admin_insert_fx_rates on public.fx_rates for insert to authenticated with check ((select auth.jwt())->'app_metadata'->>'role'='admin');
drop policy if exists aurevant_admin_read_fx_rates on public.fx_rates;
create policy aurevant_admin_read_fx_rates on public.fx_rates for select to authenticated using ((select auth.jwt())->'app_metadata'->>'role'='admin');
