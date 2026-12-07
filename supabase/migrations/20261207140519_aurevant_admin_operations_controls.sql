-- AUREVANT non-payment administrator operations controls.
-- Applied to production Supabase as 20261207140519.
-- Admin-only FX snapshots, auction configuration/lifecycle, and bid voiding.
-- Does not enable bid submission or any payment workflow.
alter table public.admin_audit_log drop constraint if exists admin_audit_log_target_table_check;
alter table public.admin_audit_log add constraint admin_audit_log_target_table_check check (target_table in ('brands','campaign_briefs','auctions','fx_rates','bids'));
create policy aurevant_admin_read_fx_rates on public.fx_rates for select to authenticated using ((select auth.jwt() -> 'app_metadata' ->> 'role') = 'admin');
create policy aurevant_admin_insert_fx_rates on public.fx_rates for insert to authenticated with check ((select auth.jwt() -> 'app_metadata' ->> 'role') = 'admin');
create policy aurevant_admin_update_auctions on public.auctions for update to authenticated using ((select auth.jwt() -> 'app_metadata' ->> 'role') = 'admin') with check ((select auth.jwt() -> 'app_metadata' ->> 'role') = 'admin');
create policy aurevant_admin_read_all_bids on public.bids for select to authenticated using ((select auth.jwt() -> 'app_metadata' ->> 'role') = 'admin');
create policy aurevant_admin_update_bid_status on public.bids for update to authenticated using ((select auth.jwt() -> 'app_metadata' ->> 'role') = 'admin') with check ((select auth.jwt() -> 'app_metadata' ->> 'role') = 'admin');
grant select,insert on public.fx_rates to authenticated;
grant select on public.bids to authenticated;
grant update (status) on public.bids to authenticated;
grant update (status,active_fx_rate_id,launch_fx_rate_id,opening_bid_usd_cents) on public.auctions to authenticated;
create or replace function public.admin_add_fx_rate(p_inr_per_usd numeric,p_source_name text,p_source_reference text,p_effective_at timestamptz)
returns uuid language plpgsql security invoker set search_path=pg_catalog,public,auth as $function$
declare v_user_id uuid:=(select auth.uid());v_id uuid;
begin
 if v_user_id is null or (select auth.jwt()->'app_metadata'->>'role') is distinct from 'admin' then raise exception 'Administrator access required' using errcode='42501';end if;
 if p_inr_per_usd is null or p_inr_per_usd<=0 or p_inr_per_usd>100000 then raise exception 'Enter a valid positive USD-INR rate' using errcode='22023';end if;
 if p_source_name is null or char_length(btrim(p_source_name))<3 or char_length(p_source_name)>120 then raise exception 'FX source name is required' using errcode='22023';end if;
 if p_source_reference is not null and char_length(p_source_reference)>500 then raise exception 'FX source reference is too long' using errcode='22023';end if;
 if p_effective_at is null or p_effective_at>now()+interval '5 minutes' then raise exception 'FX effective time cannot be in the future' using errcode='22023';end if;
 insert into public.fx_rates(base_currency,quote_currency,inr_per_usd,source_name,source_reference,effective_at) values('USD','INR',p_inr_per_usd,btrim(p_source_name),nullif(btrim(p_source_reference),''),p_effective_at) returning id into v_id;
 insert into public.admin_audit_log(actor_user_id,action,target_table,target_id,details) values(v_user_id,'fx_rate_created','fx_rates',v_id,jsonb_build_object('inr_per_usd',p_inr_per_usd,'source_name',btrim(p_source_name),'source_reference',nullif(btrim(p_source_reference),''),'effective_at',p_effective_at));
 return v_id;
end;$function$;
create or replace function public.admin_configure_auction(p_auction_id uuid,p_launch_fx_rate_id uuid,p_active_fx_rate_id uuid)
returns bigint language plpgsql security invoker set search_path=pg_catalog,public,auth as $function$
declare v_user_id uuid:=(select auth.uid());v_auction public.auctions%rowtype;v_launch public.fx_rates%rowtype;v_active public.fx_rates%rowtype;v_opening_usd_cents bigint;
begin
 if v_user_id is null or (select auth.jwt()->'app_metadata'->>'role') is distinct from 'admin' then raise exception 'Administrator access required' using errcode='42501';end if;
 select * into v_auction from public.auctions where id=p_auction_id for update;
 if not found then raise exception 'Auction not found' using errcode='P0002';end if;
 if v_auction.status='live' then raise exception 'Live auction configuration is locked' using errcode='55000';end if;
 if exists(select 1 from public.bids where auction_id=p_auction_id and status='accepted') then raise exception 'FX configuration cannot be replaced after accepted bids exist' using errcode='55000';end if;
 select * into v_launch from public.fx_rates where id=p_launch_fx_rate_id and base_currency='USD' and quote_currency='INR';
 if not found then raise exception 'Launch FX reference not found' using errcode='22023';end if;
 select * into v_active from public.fx_rates where id=p_active_fx_rate_id and base_currency='USD' and quote_currency='INR';
 if not found then raise exception 'Active FX reference not found' using errcode='22023';end if;
 v_opening_usd_cents:=round(v_auction.opening_bid_inr_paise/v_launch.inr_per_usd)::bigint;
 if v_opening_usd_cents<=0 then raise exception 'Opening USD ledger value is invalid' using errcode='22023';end if;
 update public.auctions set launch_fx_rate_id=p_launch_fx_rate_id,active_fx_rate_id=p_active_fx_rate_id,opening_bid_usd_cents=v_opening_usd_cents,updated_at=now() where id=p_auction_id;
 insert into public.admin_audit_log(actor_user_id,action,target_table,target_id,details) values(v_user_id,'auction_fx_configured','auctions',p_auction_id,jsonb_build_object('launch_fx_rate_id',p_launch_fx_rate_id,'active_fx_rate_id',p_active_fx_rate_id,'opening_bid_inr_paise',v_auction.opening_bid_inr_paise,'opening_bid_usd_cents',v_opening_usd_cents));
 return v_opening_usd_cents;
end;$function$;
create or replace function public.admin_set_auction_status(p_auction_id uuid,p_status text,p_reason text)
returns void language plpgsql security invoker set search_path=pg_catalog,public,auth as $function$
declare v_user_id uuid:=(select auth.uid());v_old_status text;
begin
 if v_user_id is null or (select auth.jwt()->'app_metadata'->>'role') is distinct from 'admin' then raise exception 'Administrator access required' using errcode='42501';end if;
 if p_status not in ('prelaunch','scheduled','paused','closed') then raise exception 'Live activation is locked until the separate bid security release gate passes' using errcode='55000';end if;
 if p_reason is null or char_length(btrim(p_reason))<5 or char_length(p_reason)>500 then raise exception 'A reason of at least five characters is required' using errcode='22023';end if;
 select status into v_old_status from public.auctions where id=p_auction_id for update;
 if not found then raise exception 'Auction not found' using errcode='P0002';end if;
 if p_status='scheduled' and not exists(select 1 from public.auctions a join public.fx_rates l on l.id=a.launch_fx_rate_id join public.fx_rates x on x.id=a.active_fx_rate_id where a.id=p_auction_id and a.opening_bid_usd_cents is not null) then raise exception 'Configure valid launch and active FX references before scheduling' using errcode='55000';end if;
 update public.auctions set status=p_status,updated_at=now() where id=p_auction_id;
 insert into public.admin_audit_log(actor_user_id,action,target_table,target_id,details) values(v_user_id,'auction_status_changed','auctions',p_auction_id,jsonb_build_object('from',v_old_status,'to',p_status,'reason',btrim(p_reason)));
end;$function$;
create or replace function public.admin_void_bid(p_bid_id uuid,p_reason text)
returns void language plpgsql security invoker set search_path=pg_catalog,public,auth as $function$
declare v_user_id uuid:=(select auth.uid());v_bid public.bids%rowtype;
begin
 if v_user_id is null or (select auth.jwt()->'app_metadata'->>'role') is distinct from 'admin' then raise exception 'Administrator access required' using errcode='42501';end if;
 if p_reason is null or char_length(btrim(p_reason))<5 or char_length(p_reason)>500 then raise exception 'A reason of at least five characters is required' using errcode='22023';end if;
 select * into v_bid from public.bids where id=p_bid_id for update;
 if not found then raise exception 'Bid not found' using errcode='P0002';end if;
 if v_bid.status<>'accepted' then raise exception 'Only accepted bids can be voided' using errcode='55000';end if;
 update public.bids set status='voided' where id=p_bid_id;
 insert into public.admin_audit_log(actor_user_id,action,target_table,target_id,details) values(v_user_id,'bid_voided','bids',p_bid_id,jsonb_build_object('auction_id',v_bid.auction_id,'brand_id',v_bid.brand_id,'amount_inr_paise',v_bid.display_amount_inr_paise,'reason',btrim(p_reason)));
end;$function$;
revoke all on function public.admin_add_fx_rate(numeric,text,text,timestamptz) from public,anon;
revoke all on function public.admin_configure_auction(uuid,uuid,uuid) from public,anon;
revoke all on function public.admin_set_auction_status(uuid,text,text) from public,anon;
revoke all on function public.admin_void_bid(uuid,text) from public,anon;
grant execute on function public.admin_add_fx_rate(numeric,text,text,timestamptz) to authenticated;
grant execute on function public.admin_configure_auction(uuid,uuid,uuid) to authenticated;
grant execute on function public.admin_set_auction_status(uuid,text,text) to authenticated;
grant execute on function public.admin_void_bid(uuid,text) to authenticated;
