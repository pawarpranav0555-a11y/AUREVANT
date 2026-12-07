# BRANDSTAGE

**Tagline:** The Global Stage for Brands.  
**Product:** Global Brand Advertising Auction and verified advertiser discovery platform.  
**Public preview:** https://aurevant.onrender.com  
**Repository:** https://github.com/pawarpranav0555-a11y/AUREVANT

## Current state
- Premium static pre-launch homepage and public information pages are committed.
- Advertiser portal and admin operations console frontend previews are committed; both are explicitly non-functional, noindex prototypes.
- Legal pages (Terms, Privacy, Refunds) are drafts requiring the operator's legal details and qualified review.
- PostgreSQL schema and atomic bid RPC migrations are committed under `supabase/migrations/`.
- Backend migrations have **not** been applied to a Supabase project or tested against a live database.
- No live authentication, advertiser onboarding, bid submission, admin console, payment gateway or campaign checkout is active.
- The Render service is a static site. GitHub commits trigger automatic deployments.

## Product invariants
- One global auction.
- USD is the canonical ledger currency; INR is a display/validation equivalent using a versioned FX reference.
- Opening bid: USD equivalent of INR 10,000.
- First bid: exactly ₹10,000. Every later bid must be at least ₹1 above the current highest accepted INR bid. No fixed increments or tiers.
- No per-bid fee. A bid is not a payment.
- Current bids and verified payments must always be shown separately.
- Only successful, verified, non-refunded campaign payments count in the lifetime paid directory.
- Never fabricate brands, bids, activity, traffic, testimonials or revenue.

## Required next steps
1. Create and configure a Supabase project; apply and test migrations.
2. Implement authentication, advertiser onboarding, server-authoritative reads/writes and admin RBAC.
3. Add database/API integration, live ranking, directory and genuine activity feed.
4. Finalize campaign duration, auction close rules, payment deadline, cancellation and refund terms.
5. Complete legal-entity, tax, privacy, advertising and cross-border legal review.
6. Obtain payment-provider merchant approval; implement hosted checkout and verified signed webhooks.
7. Run security, concurrency, FX-boundary, idempotency, refund and load tests before production launch.

Do not accept real bids or payments until the above gates are satisfied.
