begin;

alter table public.auctions drop constraint if exists auctions_ledger_currency_check;
alter table public.auctions add constraint auctions_ledger_currency_check check (ledger_currency = 'INR');
alter table public.auctions alter column ledger_currency set default 'INR';
update public.auctions set ledger_currency='INR', opening_bid_usd_cents=null,
  active_fx_rate_id=null, launch_fx_rate_id=null;

alter table public.bids alter column amount_usd_cents drop not null;
alter table public.bids alter column fx_rate_id drop not null;
update public.bids set amount_usd_cents=null, fx_rate_id=null;

alter table public.payments alter column amount_usd_cents drop not null;
update public.payments set amount_usd_cents=null, fx_rate_id=null;

create or replace function public.submit_auction_bid(
  p_auction_id uuid, p_brand_id uuid, p_bid_inr_paise bigint, p_idempotency_key text
)
returns table(bid_id uuid, accepted_amount_usd_cents bigint, accepted_amount_inr_paise bigint, accepted_at timestamptz)
language plpgsql
security definer
set search_path to 'public','auth','pg_temp'
as $function$
declare
  v_user_id uuid := auth.uid();
  v_auction public.auctions%rowtype;
  v_current_inr_paise bigint;
  v_existing public.bids%rowtype;
  v_brand_name text;
  v_new_bid public.bids%rowtype;
begin
  if v_user_id is null then
    raise exception 'Authentication required' using errcode='28000';
  end if;
  if p_auction_id is null or p_brand_id is null or p_bid_inr_paise is null
     or p_bid_inr_paise <= 0 or p_idempotency_key is null
     or length(trim(p_idempotency_key)) < 16 or length(p_idempotency_key) > 128 then
    raise exception 'Invalid bid request' using errcode='22023';
  end if;

  select * into v_auction from public.auctions where id=p_auction_id for update;
  if not found then raise exception 'Auction not found' using errcode='P0002'; end if;
  if v_auction.status <> 'live' then
    raise exception 'Auction is not accepting bids' using errcode='55000';
  end if;
  if v_auction.ledger_currency <> 'INR' then
    raise exception 'Auction must use INR settlement' using errcode='55000';
  end if;
  if not exists (select 1 from public.advertiser_members m
                 where m.brand_id=p_brand_id and m.user_id=v_user_id) then
    raise exception 'You are not authorized to bid for this brand' using errcode='42501';
  end if;

  select * into v_existing from public.bids
   where auction_id=p_auction_id and idempotency_key=p_idempotency_key;
  if found then
    if v_existing.brand_id <> p_brand_id then
      raise exception 'Idempotency key already used' using errcode='23505';
    end if;
    return query select v_existing.id, null::bigint,
      v_existing.display_amount_inr_paise, v_existing.accepted_at;
    return;
  end if;

  select max(b.display_amount_inr_paise) into v_current_inr_paise
    from public.bids b where b.auction_id=p_auction_id and b.status='accepted';

  if v_current_inr_paise is null then
    if p_bid_inr_paise <> 1000000 then
      raise exception 'The first bid must be exactly INR 10,000'
        using errcode='22023', detail='Expected INR paise: 1000000';
    end if;
  elsif p_bid_inr_paise < v_current_inr_paise + 100 then
    raise exception 'Bid must be at least INR 1 above the current highest bid'
      using errcode='22023', detail=format('Minimum INR paise: %s',v_current_inr_paise+100);
  end if;

  insert into public.bids (
    auction_id,brand_id,amount_usd_cents,display_amount_inr_paise,
    fx_rate_id,status,accepted_by,idempotency_key
  ) values (
    p_auction_id,p_brand_id,null,p_bid_inr_paise,
    null,'accepted',v_user_id,p_idempotency_key
  ) returning * into v_new_bid;

  select display_name into v_brand_name from public.brands where id=p_brand_id;
  insert into public.activity_events(auction_id,brand_id,event_type,public_summary,source_record_id)
  values(p_auction_id,p_brand_id,'bid_accepted',
    coalesce(v_brand_name,'An advertiser') || ' placed a valid bid',v_new_bid.id);

  return query select v_new_bid.id,null::bigint,
    v_new_bid.display_amount_inr_paise,v_new_bid.accepted_at;
end;
$function$;

create or replace function public.enforce_payment_matches_winning_bid()
returns trigger
language plpgsql
security definer
set search_path to 'pg_catalog','public'
as $function$
declare
  v_bid public.bids%rowtype;
  v_campaign public.campaigns%rowtype;
begin
  if new.source_bid_id is null then
    raise exception 'Payment must reference the campaign winning bid' using errcode='23514';
  end if;
  select * into v_campaign from public.campaigns where id=new.campaign_id for update;
  if not found or v_campaign.winning_bid_id is null then
    raise exception 'Campaign has no confirmed winning bid' using errcode='23514';
  end if;
  if v_campaign.winning_bid_id <> new.source_bid_id then
    raise exception 'Payment source must be the campaign winning bid' using errcode='23514';
  end if;
  select * into v_bid from public.bids
    where id=new.source_bid_id and auction_id=v_campaign.auction_id
      and brand_id=v_campaign.brand_id and status='accepted';
  if not found then raise exception 'Winning bid is not valid for this campaign' using errcode='23514'; end if;
  if new.brand_id <> v_campaign.brand_id or new.charged_currency <> 'INR'
     or new.charged_amount_minor <> v_bid.display_amount_inr_paise then
    raise exception 'Payment amount and currency must exactly match the INR winning bid' using errcode='23514';
  end if;
  return new;
end;
$function$;

create or replace view public.lifetime_verified_paid as
select p.brand_id, br.display_name as brand_name, br.category, br.country_code,
  sum(p.charged_amount_minor)::bigint as total_paid_inr_paise,
  count(*) as verified_payment_count, max(p.verified_at) as last_verified_payment_at
from public.payments p join public.brands br on br.id=p.brand_id
where p.payment_status='succeeded' and p.verified_at is not null
  and p.refunded_at is null and p.charged_currency='INR'
  and br.verification_status='verified'
group by p.brand_id,br.display_name,br.category,br.country_code;

commit;