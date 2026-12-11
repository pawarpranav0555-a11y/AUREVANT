-- Bind every Cashfree domestic campaign payment to the exact winning bid.
-- The server must supply source_bid_id; this trigger independently verifies the
-- amount and campaign/brand relationship before an order record can be inserted.
alter table public.payments
  add column if not exists source_bid_id uuid references public.bids(id);

create index if not exists payments_source_bid_idx
  on public.payments(source_bid_id)
  where source_bid_id is not null;

create unique index if not exists payments_one_successful_nonrefunded_per_campaign
  on public.payments(campaign_id)
  where payment_status = 'succeeded' and refunded_at is null;

create or replace function public.enforce_payment_matches_winning_bid()
returns trigger
language plpgsql
security definer
set search_path = pg_catalog, public
as $function$
declare
  v_bid public.bids%rowtype;
  v_campaign public.campaigns%rowtype;
begin
  if new.source_bid_id is null then
    raise exception 'Payment must reference the campaign winning bid' using errcode = '23514';
  end if;

  select * into v_campaign
  from public.campaigns
  where id = new.campaign_id
  for update;

  if not found or v_campaign.winning_bid_id is null then
    raise exception 'Campaign has no confirmed winning bid' using errcode = '23514';
  end if;

  if v_campaign.winning_bid_id <> new.source_bid_id then
    raise exception 'Payment source must be the campaign winning bid' using errcode = '23514';
  end if;

  select * into v_bid
  from public.bids
  where id = new.source_bid_id
    and auction_id = v_campaign.auction_id
    and brand_id = v_campaign.brand_id
    and status = 'accepted';

  if not found then
    raise exception 'Winning bid is not valid for this campaign' using errcode = '23514';
  end if;

  if new.brand_id <> v_campaign.brand_id
     or new.amount_usd_cents <> v_bid.amount_usd_cents
     or new.charged_currency <> 'INR'
     or new.charged_amount_minor <> v_bid.display_amount_inr_paise then
    raise exception 'Payment amount and currency must exactly match the INR winning bid' using errcode = '23514';
  end if;

  return new;
end;
$function$;

drop trigger if exists payments_match_winning_bid on public.payments;
create trigger payments_match_winning_bid
before insert or update of campaign_id, brand_id, source_bid_id,
  amount_usd_cents, charged_currency, charged_amount_minor
on public.payments
for each row execute function public.enforce_payment_matches_winning_bid();

revoke all on function public.enforce_payment_matches_winning_bid() from public, anon, authenticated;
