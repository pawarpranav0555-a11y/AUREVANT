-- Protect payment metadata and require verified brands inside the atomic bid RPC.
-- Public paid-brand metrics retain only the minimum column access needed by the invoker view.

REVOKE ALL PRIVILEGES ON TABLE public.payments FROM anon, authenticated;
GRANT SELECT (brand_id, charged_amount_minor, payment_status, verified_at, refunded_at, charged_currency)
  ON TABLE public.payments TO anon, authenticated;

DROP POLICY IF EXISTS public_read_verified_paid_payments ON public.payments;
CREATE POLICY public_read_verified_paid_payments
  ON public.payments
  FOR SELECT
  TO anon, authenticated
  USING (
    payment_status = 'succeeded'
    AND verified_at IS NOT NULL
    AND refunded_at IS NULL
    AND charged_currency = 'INR'
    AND EXISTS (
      SELECT 1 FROM public.brands br
      WHERE br.id = payments.brand_id
        AND br.verification_status = 'verified'
    )
  );

ALTER VIEW public.lifetime_verified_paid SET (security_invoker = true);

CREATE OR REPLACE FUNCTION public.submit_auction_bid(
  p_auction_id uuid,
  p_brand_id uuid,
  p_bid_inr_paise bigint,
  p_idempotency_key text
)
RETURNS TABLE(
  bid_id uuid,
  accepted_amount_usd_cents bigint,
  accepted_amount_inr_paise bigint,
  accepted_at timestamptz
)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'pg_catalog', 'public', 'auth', 'pg_temp'
AS $function$
DECLARE
  v_user_id uuid := auth.uid();
  v_auction public.auctions%rowtype;
  v_current_inr_paise bigint;
  v_existing public.bids%rowtype;
  v_brand_name text;
  v_new_bid public.bids%rowtype;
BEGIN
  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'Authentication required' USING errcode='28000';
  END IF;

  IF p_auction_id IS NULL OR p_brand_id IS NULL OR p_bid_inr_paise IS NULL
     OR p_bid_inr_paise <= 0 OR p_idempotency_key IS NULL
     OR length(trim(p_idempotency_key)) < 16 OR length(p_idempotency_key) > 128 THEN
    RAISE EXCEPTION 'Invalid bid request' USING errcode='22023';
  END IF;

  SELECT * INTO v_auction FROM public.auctions WHERE id=p_auction_id FOR UPDATE;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Auction not found' USING errcode='P0002';
  END IF;
  IF v_auction.status <> 'live' THEN
    RAISE EXCEPTION 'Auction is not accepting bids' USING errcode='55000';
  END IF;
  IF v_auction.ledger_currency <> 'INR' THEN
    RAISE EXCEPTION 'Auction must use INR settlement' USING errcode='55000';
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM public.brands br
    WHERE br.id=p_brand_id AND br.verification_status='verified'
  ) THEN
    RAISE EXCEPTION 'Brand must be verified before bidding' USING errcode='55000';
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM public.advertiser_members m
    WHERE m.brand_id=p_brand_id AND m.user_id=v_user_id
  ) THEN
    RAISE EXCEPTION 'You are not authorized to bid for this brand' USING errcode='42501';
  END IF;

  SELECT * INTO v_existing FROM public.bids
  WHERE auction_id=p_auction_id AND idempotency_key=p_idempotency_key;
  IF FOUND THEN
    IF v_existing.brand_id <> p_brand_id THEN
      RAISE EXCEPTION 'Idempotency key already used' USING errcode='23505';
    END IF;
    RETURN QUERY SELECT v_existing.id, NULL::bigint,
      v_existing.display_amount_inr_paise, v_existing.accepted_at;
    RETURN;
  END IF;

  SELECT max(b.display_amount_inr_paise) INTO v_current_inr_paise
  FROM public.bids b
  WHERE b.auction_id=p_auction_id AND b.status='accepted';

  IF v_current_inr_paise IS NULL THEN
    IF p_bid_inr_paise <> 1000000 THEN
      RAISE EXCEPTION 'The first bid must be exactly INR 10,000'
        USING errcode='22023', detail='Expected INR paise: 1000000';
    END IF;
  ELSIF p_bid_inr_paise < v_current_inr_paise + 100 THEN
    RAISE EXCEPTION 'Bid must be at least INR 1 above the current highest bid'
      USING errcode='22023',
      detail=format('Minimum INR paise: %s',v_current_inr_paise+100);
  END IF;

  INSERT INTO public.bids(
    auction_id,brand_id,amount_usd_cents,display_amount_inr_paise,
    fx_rate_id,status,accepted_by,idempotency_key
  )
  VALUES (
    p_auction_id,p_brand_id,NULL,p_bid_inr_paise,
    NULL,'accepted',v_user_id,p_idempotency_key
  )
  RETURNING * INTO v_new_bid;

  SELECT display_name INTO v_brand_name FROM public.brands WHERE id=p_brand_id;
  INSERT INTO public.activity_events(
    auction_id,brand_id,event_type,public_summary,source_record_id
  )
  VALUES (
    p_auction_id,p_brand_id,'bid_accepted',
    coalesce(v_brand_name,'An advertiser') || ' placed a valid bid',
    v_new_bid.id
  );

  RETURN QUERY SELECT v_new_bid.id,NULL::bigint,
    v_new_bid.display_amount_inr_paise,v_new_bid.accepted_at;
END;
$function$;

-- Keep submit_auction_bid EXECUTE revoked from anon/authenticated until the
-- independent bid-security, concurrency, and end-to-end release checks pass.
