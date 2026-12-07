-- Atomic server-side bid acceptance.
-- This function is intentionally callable only by authenticated advertisers.
-- Auction row locking serializes concurrent bids for the same auction.

create or replace function public.submit_auction_bid(
  p_auction_id uuid,
  p_brand_id uuid,
  p_bid_inr_paise bigint,
  p_idempotency_key text
)
returns table (
  bid_id uuid,
  accepted_amount_usd_cents bigint,
  accepted_amount_inr_paise bigint,
  accepted_at timestamptz
)
language plpgsql
security definer
set search_path = public, auth, pg_temp
as $$
declare
  v_user_id uuid := auth.uid();
  v_auction public.auctions%rowtype;
  v_fx public.fx_rates%rowtype;
  v_current_usd_cents bigint;
  v_current_inr_paise bigint;
  v_expected_inr_paise bigint;
  v_candidate_usd_cents bigint;
  v_increment_paise bigint;
  v_existing public.bids%rowtype;
  v_brand_name text;
  v_new_bid public.bids%rowtype;
begin
  if v_user_id is null then
    raise exception 'Authentication required' using errcode = '28000';
  end if;
  if p_auction_id is null or p_brand_id is null
     or p_bid_inr_paise is null or p_bid_inr_paise <= 0
     or p_idempotency_key is null or length(trim(p_idempotency_key)) < 16
     or length(p_idempotency_key) > 128 then
    raise exception 'Invalid bid request' using errcode = '22023';
  end if;

  -- Lock one auction row so two simultaneous bids cannot both win validation.
  select * into v_auction
  from public.auctions
  where id = p_auction_id
  for update;

  if not found then
    raise exception 'Auction not found' using errcode = 'P0002';
  end if;
  if v_auction.status <> 'live' then
    raise exception 'Auction is not accepting bids' using errcode = '55000';
  end if;
  if v_auction.active_fx_rate_id is null or v_auction.launch_fx_rate_id is null
     or v_auction.opening_bid_usd_cents is null then
    raise exception 'Auction launch and active FX references must be configured' using errcode = '55000';
  end if;

  -- Verify brand authority before returning even an idempotent retry.
  if not exists (
    select 1 from public.advertiser_members m
    where m.brand_id = p_brand_id and m.user_id = v_user_id
  ) then
    raise exception 'You are not authorized to bid for this brand' using errcode = '42501';
  end if;

  -- Idempotent retries return the original accepted bid without creating another.
  select * into v_existing
  from public.bids
  where auction_id = p_auction_id
    and idempotency_key = p_idempotency_key;
  if found then
    if v_existing.brand_id <> p_brand_id then
      raise exception 'Idempotency key already used' using errcode = '23505';
    end if;
    return query select v_existing.id, v_existing.amount_usd_cents,
                        v_existing.display_amount_inr_paise, v_existing.accepted_at;
    return;
  end if;

  select max(b.amount_usd_cents) into v_current_usd_cents
  from public.bids b
  where b.auction_id = p_auction_id and b.status = 'accepted';

  -- Choose launch FX only for the opening bid; later bids use the active snapshot.
  select * into v_fx
  from public.fx_rates
  where id = case when v_current_usd_cents is null
                  then v_auction.launch_fx_rate_id
                  else v_auction.active_fx_rate_id end
    and base_currency = 'USD'
    and quote_currency = 'INR';
  if not found then
    raise exception 'Valid USD-INR FX reference not found' using errcode = '55000';
  end if;

  if v_current_usd_cents is null then
    -- First valid bid equals the INR 10,000 opening amount, converted at
    -- the auction's explicitly configured launch reference rate.
    v_expected_inr_paise := v_auction.opening_bid_inr_paise;
  else
    -- Convert the current USD-ledger leader into INR using this bid's
    -- active, versioned FX snapshot, then apply the agreed increment tier.
    v_current_inr_paise := round(v_current_usd_cents * v_fx.inr_per_usd)::bigint;
    if v_current_inr_paise < 5000000 then
      v_increment_paise := 378600;
    elsif v_current_inr_paise < 10000000 then
      v_increment_paise := 878600;
    else
      v_increment_paise := 1578600;
    end if;
    v_expected_inr_paise := v_current_inr_paise + v_increment_paise;
  end if;

  if p_bid_inr_paise <> v_expected_inr_paise then
    raise exception 'Bid must equal the exact next valid increment'
      using errcode = '22023',
            detail = format('Expected INR paise: %s', v_expected_inr_paise);
  end if;

  -- INR paise divided by INR/USD gives USD cents. Round to ledger minor unit.
  if v_current_usd_cents is null then
    v_candidate_usd_cents := v_auction.opening_bid_usd_cents;
    if v_candidate_usd_cents <> round(p_bid_inr_paise / v_fx.inr_per_usd)::bigint then
      raise exception 'Configured opening USD amount does not match the launch FX reference'
        using errcode = '55000';
    end if;
  else
    v_candidate_usd_cents := round(p_bid_inr_paise / v_fx.inr_per_usd)::bigint;
  end if;
  if v_candidate_usd_cents <= coalesce(v_current_usd_cents, 0) then
    raise exception 'Bid does not exceed the current global leader' using errcode = '22023';
  end if;

  insert into public.bids (
    auction_id, brand_id, amount_usd_cents, display_amount_inr_paise,
    fx_rate_id, status, accepted_by, idempotency_key
  ) values (
    p_auction_id, p_brand_id, v_candidate_usd_cents, p_bid_inr_paise,
    v_fx.id, 'accepted', v_user_id, p_idempotency_key
  )
  returning * into v_new_bid;

  select display_name into v_brand_name
  from public.brands where id = p_brand_id;

  insert into public.activity_events (
    auction_id, brand_id, event_type, public_summary, source_record_id
  ) values (
    p_auction_id, p_brand_id, 'bid_accepted',
    coalesce(v_brand_name, 'An advertiser') || ' placed a valid bid',
    v_new_bid.id
  );

  return query select v_new_bid.id, v_new_bid.amount_usd_cents,
                      v_new_bid.display_amount_inr_paise, v_new_bid.accepted_at;
end;
$$;

revoke all on function public.submit_auction_bid(uuid, uuid, bigint, text) from public, anon;
grant execute on function public.submit_auction_bid(uuid, uuid, bigint, text) to authenticated;
