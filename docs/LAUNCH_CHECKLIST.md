# AUREVANT non-payment launch checklist

This checklist is an operational release gate. A checkbox means code or configuration exists only where stated; do not mark a production check complete until the named test has passed and evidence is recorded.

## Implemented in source and production database
- [x] Public homepage and information pages, including auction rules, FAQ, categories, How It Works and Legal & Trust Centre.
- [x] Exact first bid rule: ₹10,000; later accepted bids must be at least ₹1 above the current highest accepted INR bid.
- [x] Advertiser email/password signup and sign-in UI.
- [x] Advertiser brand submission with pending review and owner membership.
- [x] Password reset request and recovery-password update flow in the portal code.
- [x] Advertiser brand portfolio status view and campaign workspace link.
- [x] Campaign brief draft and submission workflow with ownership RLS.
- [x] Admin console: advertiser moderation, campaign brief review and audit history.
- [x] Admin console: create immutable FX snapshots, configure launch/active FX, move auction between prelaunch/scheduled/paused/closed, inspect accepted bids and void a bid with a reason.
- [x] Admin operations RPCs are invoker-security functions and require trusted app_metadata.role=admin.
- [x] Anonymous execution of admin RPCs is revoked. Client execution of submit_auction_bid remains revoked.
- [x] Database RLS policies consolidated and query-plan performance warnings cleared in the latest Supabase advisor run.
- [x] Shared UI theme includes responsive surfaces, focus states, subtle motion and prefers-reduced-motion handling.
- [x] Static site validation script and GitHub Actions workflow added; latest main run passed.\n- [x] Least-privilege Data API grants applied for security-invoker views and advertiser/admin workflows; anonymous access to campaign briefs and admin audit logs revoked.

## Requires owner configuration or real-world inputs
- [ ] Project owner must provision the intended administrator account with trusted Supabase Auth app_metadata.role=admin.
- [ ] Operator must supply a real, documented USD-INR FX source and reference; no rate is fabricated or prefilled.
- [ ] Configure launch and active FX snapshots in the Admin Console after a valid source is chosen.
- [ ] Confirm Supabase Auth email confirmation, SMTP delivery, redirect URLs and password recovery settings in the actual project.
- [ ] Confirm support email, legal entity, registered address, registration and tax details, and grievance/privacy contact.
- [ ] Define actual ad inventory, creative specifications, campaign duration, auction close/tie rules, winner obligations and cancellation terms.
- [ ] Obtain qualified legal review for India and cross-border advertising, tax/GST, privacy/DPDP, consumer protection, IP, sanctions, FEMA/export and grievance obligations.

## Required end-to-end verification before live use
- [x] GitHub Actions static-site workflow passed on main commit 30ee488270c66be8bd9c4b887e43d1887fb1dd5e.
- [ ] Test administrator sign-in with the provisioned account, role denial for ordinary accounts and sign-out/session expiry.
- [ ] Test advertiser signup, email confirmation, sign-in, password reset, brand submission, status visibility and ownership isolation.
- [ ] Test brand moderation states and campaign brief review actions; verify each action appears in the audit log.
- [ ] Test FX snapshot creation with a real source, launch/active selection, conversion rounding and configuration lock after accepted bids.
- [ ] Test auction status transitions and ensure live is rejected.
- [ ] Test bid voiding, ranking recomputation and audit history using controlled test records only.
- [ ] Independently review public views, grants, RLS, RPC execution rights and database backups.
- [ ] Test mobile and desktop layouts, keyboard navigation, screen-reader labels, contrast, reduced motion and common browsers.
- [ ] Run performance, uptime, monitoring, backup restore and incident-response drills.
- [x] Render deployment for main commit 30ee488270c66be8bd9c4b887e43d1887fb1dd5e is live.\n- [ ] Browser-level smoke-test all public pages on production.

## Intentionally disabled / deferred
- [x] Payment gateway, checkout, UPI/cards, payment webhooks, refunds and reconciliation remain out of scope until merchant/provider permission and legal approval.
- [x] Auction live activation is blocked in the Admin Console.
- [x] submit_auction_bid is not executable by anon or authenticated client roles pending the separate bid-security release gate.
- [ ] Enable live bid RPC only after independent security/concurrency/FX review and explicit owner release.
- [ ] Enable payment processing only after provider approval, signed webhook verification, server-side reconciliation, refunds and legal review.

## Current verified production state (7 December 2026)
- Supabase project: AUREVANT, region ap-south-1, ACTIVE_HEALTHY.
- Auction: prelaunch; opening INR amount is ₹10,000.
- FX references: none recorded yet; opening USD ledger amount remains unset.
- Accepted bids: zero.
- Critical security findings: none in latest Supabase issues run.
- Performance warnings: none in latest Supabase issues run.\n- Data API grants: public read views can use RLS-protected base tables; anon cannot access campaign briefs/admin audit log or execute write operations.
- Admin access: not provisioned/verified in this task.
- Latest source is merged to main and the matching Render deployment is live. Browser-level smoke testing and account-level end-to-end tests remain.
