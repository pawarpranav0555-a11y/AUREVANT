# AUREVANT auction and winner-payment rules

Status: canonical product rule set for the India-first launch.

## 1. One global auction
- There is one global advertising placement auction.
- Bidding, ranking, displayed bid values and domestic settlement are INR-only.
- No fixed USD/INR exchange rate, FX snapshot, or USD accounting ledger is used for the India launch.
- The opening bid is exactly INR 10,000 (1,000,000 paise).
- The first accepted bid must equal INR 10,000 exactly.
- Every later accepted bid must be at least INR 1 (100 paise) above the highest currently accepted bid.
- There are no fixed increments, bid tiers, or per-bid fees. Any amount at or above the minimum next bid is valid.
- A higher accepted bid moves that advertiser to rank #1. Ranking is by accepted INR paise.
- A bid is an auction commitment, not an immediate payment.

## 2. Winner payment
- The advertiser with the highest valid bid when the auction closes is the winner, subject to the published auction close and moderation rules.
- The winner's campaign payment amount is exactly that winning bid amount. There is no separate additional campaign fee.
- Only the winner is asked to pay, after the win is confirmed. Losing advertisers are not charged.
- Domestic checkout charges INR for the exact winning bid amount. The amount must be copied from the server-verified winning bid; the browser must never choose or alter it.
- A campaign becomes paid/eligible for activation only after server-side Cashfree verification confirms the payment.
- Failed, pending, duplicate, refunded, disputed, or charged-back payments must not count as verified paid revenue or activate a campaign.
- If a winner does not pay by the deadline, apply only the non-payment/next-winner process published and approved before launch. Do not silently charge the next bidder.

## 3. Example
1. Brand A bids ₹10,000 and becomes #1.
2. Brand B bids ₹10,001 and becomes #1.
3. Brand C bids ₹10,500 and becomes #1.
4. If Brand C wins at auction close, its campaign payment is ₹10,500. Brands A and B are not charged.

## 4. International payments
- International payment methods are deferred and are not part of the India-first launch.
- The platform may add international payment and currency display later after provider approval and legal/compliance review. No international exchange rate is fixed or assumed now.

## 5. Release safeguards
- Do not accept live bids until bid RPC authorization, concurrency, idempotency, auction-close behavior and ranking are independently tested.
- Do not collect live payments until domestic merchant approval, server-side order creation, signature/webhook verification, refund/reconciliation handling and final legal terms are tested and ready.
