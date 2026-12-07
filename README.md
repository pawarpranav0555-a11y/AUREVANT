# BRANDSTAGE

**Tagline:** The Global Stage for Brands.  
**Product:** Global Brand Advertising Auction and verified advertiser discovery platform.  
**Public preview:** https://aurevant.onrender.com  
**Repository:** https://github.com/pawarpranav0555-a11y/AUREVANT

## Current state
- Premium static pre-launch homepage and public information pages are committed.
- Advertiser portal and admin operations console frontend previews are committed; both are explicitly non-functional, noindex prototypes.
- Legal pages (Terms, Privacy, Refunds) are drafts requiring the operator's legal details and qualified review.
- Supabase schema and open-increment bid RPC migrations are applied to project `btbavrsqpsaljarwkxem`.
- Public read models are deployed for auction status, verified live ranking, lifetime verified paid brands and genuine activity events.
- Base tables remain closed to public client reads and writes; the public website uses read-only views only.
- Live authentication, advertiser onboarding, admin console, payment gateway and campaign checkout are not active. The bid RPC is disabled for all client roles until advertiser onboarding, admin authorization and the final security review are complete. The auction remains pre-launch and cannot accept bids.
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
1. Finish security review of the public views, bid RPC and database access model.
2. Implement authentication, advertiser onboarding, brand verification, server-authoritative writes and admin RBAC.
3. Add secure registration and moderation workflows; keep public ranking and directory read-only.
4. Finalize campaign duration, auction close rules, payment deadline, cancellation and refund terms.
5. Complete legal-entity, tax, privacy, advertising and cross-border legal review.
6. Obtain payment-provider merchant approval; implement hosted checkout and verified signed webhooks.
7. Run security, concurrency, FX-boundary, idempotency, refund and load tests before production launch.

Do not accept real bids or payments until the above gates are satisfied.

## Advertiser portal

- `advertiser.html` provides Supabase Auth sign-up/sign-in and authenticated brand submission.
- Brand submissions are created with `pending` verification status and an owner membership through `public.register_advertiser_brand`.
- The RPC validates the signed-in user, brand name, website format, category length, and two-letter country code. It is executable only by `authenticated` users; it does not approve or publish brands.
- Email confirmation depends on the Supabase Auth project settings. The auction remains pre-launch; live bidding and payment collection remain disabled.
