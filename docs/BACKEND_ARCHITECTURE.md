# AUREVANT backend architecture (implementation plan)

## Selected foundation
- PostgreSQL as the authoritative transactional store.
- Supabase is the initial development candidate for managed PostgreSQL and authentication.
- The existing Render site remains a static public frontend until an API is built and deployed.
- The initial free tier is for development/testing only. Supabase Free currently includes 500 MB database, 5 GB egress and 50,000 MAU, but projects may pause after one week of inactivity and automatic backups are not included. Reassess before production.
- Never put the Supabase service-role key or payment credentials in browser code.

## Non-negotiable auction invariants
1. USD is the canonical ledger currency; INR is a display/validation equivalent using a versioned FX reference.
2. Opening bid remains the USD equivalent of INR 10,000, fixed using the documented launch FX rate.
3. INR-equivalent increments remain exactly ₹3,786 below ₹50,000; ₹8,786 from ₹50,000 to below ₹1,00,000; and ₹15,786 at/above ₹1,00,000.
4. A bid is not a payment. No per-bid fee.
5. Only the server may accept bids. A database transaction must lock the auction state, calculate the exact next bid, verify the submitted amount and FX snapshot, write an immutable bid event, and commit atomically.
6. Idempotency keys prevent duplicate bid submissions. Concurrent bid tests are mandatory.
7. Current bids and verified paid totals are separate concepts. Only succeeded, verified, non-refunded payments count in the lifetime directory.
8. No simulated events, paid brands, bids, checkout success, traffic or revenue.

## Initial data model
The first migration establishes auctions, FX snapshots, brands, advertiser memberships, bids, campaigns, payment records, activity events, and read models for current bids and lifetime verified payments. Base tables have RLS enabled and no client write policies. Do not expose them directly to browsers.

## Still required before any live transactions
- Supabase project creation and region selection.
- Auth flows, email verification, advertiser ownership and admin RBAC.
- Server-side bid RPC/API with row locking and concurrency/idempotency tests.
- FX source selection and launch-rate approval.
- Admin review, brand verification, moderation and audit trail.
- Payment provider approval, hosted checkout, signed raw-body webhook verification, server-side status checks, refund/chargeback reconciliation.
- Final campaign duration, close rules, payment deadline, cancellation and refund policy.
- Legal review, privacy notice, terms, tax and cross-border checks.
- Monitoring, backups, abuse controls, load tests and incident procedures.

## Current launch status
Schema foundation only. No Supabase project has been connected, no credentials have been created, and no live API, authentication, bidding or payment flow is active. The static preview must continue to display its pre-launch notice.
