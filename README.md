# AUREVANT

**Tagline:** The Global Stage for Brands.  
**Product:** Global Brand Advertising Auction and verified advertiser discovery platform.  
**Public preview:** https://aurevant.onrender.com  
**Repository:** https://github.com/pawarpranav0555-a11y/AUREVANT

## Current state
- Premium static pre-launch homepage and public information pages are committed.
- `advertiser.html` supports Supabase email/password sign-up/sign-in and pending brand submission.
- `campaign-workspace.html` provides an authenticated, RLS-protected campaign brief workspace (drafts and review submissions only; no campaign publishing or payments).
- `admin.html` is a noindex moderation console gated by trusted Supabase `app_metadata.role = admin`; it supports brand verification, campaign brief review and an audit trail.
- Legal pages (Terms, Privacy, Refunds) are drafts requiring the operator's legal details and qualified review.
- Supabase schema and open-increment bid RPC migrations are applied to project `btbavrsqpsaljarwkxem`.
- Public read models are deployed for auction status, verified live ranking, lifetime verified paid brands and genuine activity events.
- Base tables remain closed to public client reads and writes; the public website uses read-only views only.
- Advertiser authentication and brand onboarding are implemented. Campaign brief planning and admin moderation workflows are implemented in the app and database; the admin console remains inaccessible until an authorized project owner assigns the trusted `app_metadata.role = admin` claim to the intended administrator. Cashfree order creation, signed webhook verification and server-side payment reconciliation functions are deployed, but live checkout remains gated pending merchant approval, real sandbox verification, legal completion and final operational testing. The bid RPC remains disabled for client roles pending final auction security review. The auction remains pre-launch and cannot accept bids. The public site and advertiser account / brand-submission flow may be available; bidding and paid campaign checkout remain disabled.
- The Render service is a static site configured for automatic deployments from `main`; confirm the latest commit is live in Render before calling a source update publicly deployed.

## Product invariants
- One global auction.
- INR is the sole bidding, ranking and domestic settlement currency. International payment methods and FX conversion are deferred.
- Opening bid: INR 10,000.
- First bid: exactly ₹10,000. Every later bid must be at least ₹1 above the current highest accepted INR bid. No fixed increments or tiers.
- No per-bid fee. A bid is not a payment.
- Current bids and verified payments must always be shown separately.
- Only successful, verified, non-refunded campaign payments count in the lifetime paid directory.
- Never fabricate brands, bids, activity, traffic, testimonials or revenue.

## Required next steps
1. Complete independent security review of public views, bid RPC, concurrency, idempotency and database access model.
2. Implement authentication, advertiser onboarding, brand verification, server-authoritative writes and admin RBAC.
3. Add secure registration and moderation workflows; keep public ranking and directory read-only.
4. Finalize campaign duration, auction close rules, payment deadline, cancellation and refund terms.
5. Complete legal-entity, tax, privacy, advertising and cross-border legal review.
6. Complete Cashfree merchant approval, sandbox payment, signed webhook and settlement-to-bank verification. International methods remain deferred.
7. Run security, concurrency, idempotency, refund and load tests before production launch.

Do not accept real bids or payments until the above gates are satisfied.


## Canonical auction and winner-payment rules
- See `docs/AUCTION_AND_WINNER_PAYMENT_RULES.md` for the authoritative product rules.
- Opening bid: exactly ₹10,000. Every later bid must be at least ₹1 above the current highest accepted INR bid; no fixed increments or tiers.
- Highest valid INR bid ranks first. Bidding does not charge the advertiser.
- The auction winner's campaign payment equals the exact winning bid. No separate campaign fee is added.
- India-first checkout charges INR for that exact winning amount. International checkout stays disabled until explicit provider approval.
- Production database migration `202612110001_winner_bid_payment_binding` binds each payment record to the campaign's winning bid and rejects amount/currency mismatches.

## Advertiser portal

- `advertiser.html` provides Supabase Auth sign-up/sign-in and authenticated brand submission.
- Brand submissions are created with `pending` verification status and an owner membership through `public.register_advertiser_brand`.
- The RPC validates the signed-in user, brand name, website format, category length, and two-letter country code. It is executable only by `authenticated` users; it does not approve or publish brands.
- Email confirmation depends on the Supabase Auth project settings. The auction remains pre-launch; live bidding and payment collection remain disabled.


## Non-payment workflows added (7 December 2026)
- Campaign brief records are stored in `public.campaign_briefs` with RLS policies restricting advertiser access to their own brand memberships and briefs.
- Admin moderation uses trusted `app_metadata.role = admin` claims, invoker-security RPCs, and `public.admin_audit_log`.
- Admin access is not self-service and must be provisioned by a project owner through Supabase Auth administration. Never use user-editable metadata for authorization.
- New pages: `campaign-workspace.html` and `admin.html`.
- New migration references: `supabase/migrations/20261207070000_campaign_briefs.sql` and `supabase/migrations/20261207071000_admin_moderation.sql`.
- These changes do not enable live bidding, payment collection, checkout, refunds or campaign activation.


## Admin operations and launch controls (7 December 2026)
- Admin Console includes brand moderation, campaign brief review, audit history, auction status controls and bid voiding.
- Production Supabase migrations aurevant_admin_operations_controls and aurevant_rls_policy_performance are applied and stored in supabase/migrations/.
- Admin RPCs use invoker security, trusted app_metadata.role=admin, and are not executable by anon. Client execution of submit_auction_bid remains disabled.
- Live auction transition is blocked in the admin console. Auction remains prelaunch until owner configuration and independent security review are complete.
- Advertiser portal includes a brand portfolio view, campaign workspace entry and password recovery update flow.
- Legal & Trust Centre links draft policies and identifies missing operator/legal details.
- A dependency-free static-site checker and GitHub Actions workflow are included.
- Latest Supabase advisor run: no critical security findings and no performance warnings. This is not a substitute for end-to-end user testing.
- No bids have been inserted. Payments, checkout and payment webhooks remain intentionally deferred.


## Latest release verification
- Main commit 30ee488270c66be8bd9c4b887e43d1887fb1dd5e passed the GitHub Actions static-site quality workflow.
- Render static-site deployment for that commit is live at https://aurevant.onrender.com.
- Browser-level production smoke testing, admin provisioning and advertiser end-to-end tests remain release tasks.
- Supabase latest advisor run reports no issues; auction remains prelaunch with no FX rates and no accepted bids.

- A final least-privilege Data API grant migration was applied and recorded. Security-invoker public views now have the required RLS-protected base-table SELECT grants; advertiser signup/portfolio and admin/brief workflows have only their required grants. Anonymous access to campaign briefs and admin audit logs is revoked.
- Verified: anon cannot read campaign briefs or admin audit logs, cannot insert into core tables, and cannot execute the bid RPC. No payment writes are granted.
