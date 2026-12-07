# Bid API acceptance contract

The database RPC `public.submit_auction_bid` is the only planned advertiser bid-write path.

## Request
- Authenticated Supabase user session.
- Auction UUID and brand UUID.
- Exact INR bid in paise (integer).
- Client-generated idempotency key of at least 16 characters.

## Server checks
- Auction row is locked with `FOR UPDATE` to serialize concurrent bid attempts.
- Auction must be live and have an explicitly configured USD-INR FX reference.
- User must be a member of the brand.
- The first bid must equal exactly ₹10,000 (1,000,000 paise).
- Every later bid must be at least 100 paise higher than the current highest accepted INR bid. Any larger amount is valid; there are no fixed increments or tiers.
- The INR amount is authoritative for ranking. Store its USD-cent conversion and the selected versioned FX snapshot for the ledger.
- Duplicate idempotency retries return the original bid.
- Accepted bids generate a database-recorded activity event.

## Important review gate
This migration is code only and has not been run against a Supabase project. Before launch, test FX rounding at tier boundaries, first-bid opening conversion, simultaneous bid submissions, idempotent retries, brand membership authorization, and transaction rollback. The auction must remain in prelaunch until an administrator has configured a verified FX rate and deliberately set its status to live. No payment is taken by this RPC.
