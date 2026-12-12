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
- [x] Admin console: manage auction lifecycle between prelaunch/scheduled/paused/closed, inspect accepted bids and void a bid with a reason.
- [x] Admin operations RPCs are invoker-security functions and require trusted app_metadata.role=admin.
- [x] Anonymous execution of admin RPCs is revoked. Client execution of submit_auction_bid remains revoked.
- [x] Database RLS policies consolidated and query-plan performance warnings cleared in the latest Supabase advisor run.
- [x] Shared UI theme includes responsive surfaces, focus states, subtle motion and prefers-reduced-motion handling.
- [x] Static site validation script and GitHub Actions workflow added; latest main run passed.
- [x] Least-privilege Data API grants applied for security-invoker views and advertiser/admin workflows; anonymous access to campaign briefs and admin audit logs revoked.
- [x] 12 December security hardening: removed table-level anon/authenticated SELECT on payments; retained only the six aggregate columns behind verified-paid RLS and changed lifetime_verified_paid to security-invoker.
- [x] 12 December security hardening: submit_auction_bid now checks brand verification inside the atomic transaction; anon/authenticated execution remains revoked.

## Requires owner configuration or real-world inputs
- [ ] Project owner must provision the intended administrator account with trusted Supabase Auth app_metadata.role=admin.
- [ ] No FX source or fixed exchange rate is required for the INR-only launch.
- [ ] Do not configure FX snapshots for the India-first INR-only launch.
- [ ] Confirm Supabase Auth email confirmation, SMTP delivery, redirect URLs and password recovery settings in the actual project.
- [ ] Confirm support email, legal entity, registered address, registration and tax details, and grievance/privacy contact.
- [ ] Define actual ad inventory, creative specifications, campaign duration, auction close/tie rules, winner obligations and cancellation terms.
- [ ] Obtain qualified legal review for India and cross-border advertising, tax/GST, privacy/DPDP, consumer protection, IP, sanctions, FEMA/export and grievance obligations.

## Required end-to-end verification before live use
- [x] GitHub Actions static-site workflow passed on main commit 2e02703616155812e0c49163bd4fdbddbae13fd1.
- [ ] Test administrator sign-in with the provisioned account, role denial for ordinary accounts and sign-out/session expiry.
- [ ] Test advertiser signup, email confirmation, sign-in, password reset, brand submission, status visibility and ownership isolation.
- [ ] Test brand moderation states and campaign brief review actions; verify each action appears in the audit log.
- [ ] Test bid validation, INR amount integrity, concurrent submissions and idempotency; live bid RPC remains disabled until these tests pass.
- [ ] Test auction status transitions and ensure live is rejected.
- [ ] Test bid voiding, ranking recomputation and audit history using controlled test records only.
- [ ] Independently review public views, grants, RLS, RPC execution rights and database backups.
- [ ] Test mobile and desktop layouts, keyboard navigation, screen-reader labels, contrast, reduced motion and common browsers.
- [ ] Run performance, uptime, monitoring, backup restore and incident-response drills.
- [x] Latest Render deployment currently verified is commit 11aac44487503ef53d7875afbb09e1109bff2e1f; newer main commits are pending Render deployment.
- [ ] Browser-level smoke-test all public pages on production.

## Intentionally disabled / deferred
- [x] Cashfree integration code and reconciliation foundations are deployed; live checkout remains gated until merchant approval, sandbox verification, refunds and legal approval. International payments are deferred.
- [x] Auction live activation is blocked in the Admin Console.
- [x] submit_auction_bid is not executable by anon or authenticated client roles pending the separate bid-security release gate.
- [ ] Enable live bid RPC only after independent security/concurrency review and explicit owner release.
- [ ] Enable payment processing only after provider approval, signed webhook verification, server-side reconciliation, refunds and legal review.

## Current verified production state (12 December 2026)
- Supabase project: AUREVANT, region ap-south-1, ACTIVE_HEALTHY.
- Auction: prelaunch; opening INR amount is ₹10,000.
- India-first currency: INR only. International payments are deferred.
- Accepted bids: zero.
- Security follow-up: public payment metadata access and verified-brand bid guard were hardened on 12 December. Supabase advisor still reports the intentional authenticated admin_list_payment_records SECURITY DEFINER RPC and two service-only RLS tables without policies; these remain under review.
- Performance warnings: none in latest Supabase issues run.
- Data API grants: public read views can use RLS-protected base tables; anon cannot access campaign briefs/admin audit log or execute write operations.
- Admin access: not provisioned/verified in this task.
- Latest source is committed to main; Render deployment of newer commits is still pending. Browser-level smoke testing and account-level end-to-end tests remain.
