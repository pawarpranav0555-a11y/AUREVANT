-- AUREVANT least-privilege Data API grants for security-invoker views and workflows.
-- Applied to production as 20261207141420. RLS remains the row-level authorization boundary.
-- No payment writes or client bid execution are granted.

revoke all privileges on table public.auctions from anon, authenticated;
grant select on table public.auctions to anon, authenticated;
grant update (status, active_fx_rate_id, launch_fx_rate_id, opening_bid_usd_cents) on table public.auctions to authenticated;

revoke all privileges on table public.brands from anon, authenticated;
grant select on table public.brands to anon, authenticated;
grant insert on table public.brands to authenticated;
grant update (verification_status) on table public.brands to authenticated;

revoke all privileges on table public.advertiser_members from anon, authenticated;
grant select, insert on table public.advertiser_members to authenticated;

revoke all privileges on table public.bids from anon, authenticated;
grant select on table public.bids to anon, authenticated;
grant update (status) on table public.bids to authenticated;

revoke all privileges on table public.payments from anon, authenticated;
grant select on table public.payments to anon, authenticated;

revoke all privileges on table public.activity_events from anon, authenticated;
grant select on table public.activity_events to anon, authenticated;
grant insert on table public.activity_events to authenticated;

revoke all privileges on table public.fx_rates from anon, authenticated;
grant select, insert on table public.fx_rates to authenticated;

revoke all privileges on table public.campaign_briefs from anon, authenticated;
grant select, insert, update on table public.campaign_briefs to authenticated;

revoke all privileges on table public.admin_audit_log from anon, authenticated;
grant select, insert on table public.admin_audit_log to authenticated;
grant usage, select on sequence public.admin_audit_log_id_seq to authenticated;
