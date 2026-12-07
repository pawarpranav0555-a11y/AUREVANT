# AUREVANT Launch Checklist

This checklist is an operational gate, not evidence that a check has passed. Mark an item complete only after the named owner has tested it in the target environment and recorded evidence.

## Public website and content
- [x] Homepage and public information pages are present in the repository.
- [x] Auction rules page states INR 10,000 as the exact opening bid.
- [x] Later bid minimum is INR 1 above the current highest accepted INR bid; there are no fixed increments or tiers.
- [x] FAQ, category discovery and How It Works pages are present.
- [x] Sitemap includes the new public pages.
- [ ] Verify every public navigation link on desktop and mobile.
- [ ] Check keyboard navigation, focus visibility, semantic headings and screen-reader labels.
- [ ] Check image alt text, contrast, reduced-motion and responsive layout at common viewport widths.
- [ ] Confirm canonical URLs, robots directives, Open Graph metadata and sitemap accessibility in production.

## Advertiser workflow (non-payment)
- [x] Supabase email/password sign-up and sign-in UI is present.
- [x] Brand submission calls the authenticated registration RPC and remains pending review.
- [x] Password reset email request is available from the advertiser portal.
- [ ] Test signup, email confirmation, sign-in, sign-out and password reset end-to-end in the configured Supabase Auth project.
- [ ] Test brand submission validation, duplicate handling and ownership membership.
- [ ] Verify pending/rejected/suspended brands are never exposed as verified public brands.

## Campaign planning and admin moderation (non-payment)
- [x] Campaign brief workspace supports draft and review submission.
- [x] Admin console checks trusted `app_metadata.role = admin`.
- [x] Admin moderation supports brand verify/reject/suspend/return-to-pending, campaign brief approve/archive and audit history.
- [ ] Project owner must provision the intended admin claim in Supabase Auth; the page cannot grant itself access.
- [ ] Test all moderation RPCs with an authorized admin and a normal advertiser account.
- [ ] Review audit-log completeness, actor identity, immutable history and unauthorized access denial.
- [ ] Implement and test secure admin controls for FX-rate activation, auction lifecycle, bid review/voiding and campaign-term configuration before launch. These controls are not currently implemented in the admin console.

## Auction and data integrity (non-payment)
- [x] Product specification and current bid migration specify exact INR 10,000 opening bid.
- [x] Current bid migration specifies a minimum INR 1 increase after the opening bid.
- [x] USD is the canonical ledger and each accepted bid retains an FX reference.
- [ ] Independently review the applied database migration state against repository migration files.
- [ ] Test FX conversion boundaries, rounding, stale FX references and opening-bid conversion.
- [ ] Test simultaneous bids, idempotency replay, authorization and bid ordering.
- [ ] Review public views for data leakage and ensure empty states never fabricate rankings or activity.
- [ ] Keep the bid RPC unavailable to client roles until the final security review and operational controls are approved.
- [ ] Do not set the auction to live until an authorized operator completes the documented launch gate.

## Legal and operational
- [ ] Replace draft legal placeholders with the actual operating entity, registered address, grievance contact and support channels.
- [ ] Obtain qualified review for company/KYC, GST, cross-border tax/FEMA, consumer protection, advertising, privacy/DPDP, sanctions, refunds and disputes.
- [ ] Finalize campaign deliverables, duration, auction close rules, payment deadline, cancellation and refund policy.
- [ ] Configure monitoring, backups, alerting, incident response, rate limiting and abuse controls.
- [ ] Run production smoke tests and document rollback procedure.

## Payments (intentionally deferred)
- [ ] Obtain merchant/provider approval.
- [ ] Implement hosted/tokenized checkout only.
- [ ] Implement signed raw-body webhook verification, idempotency and server-side payment status verification.
- [ ] Implement refund, chargeback and reconciliation workflows.
- [ ] Never collect card PAN/CVV, UPI PIN, OTP or banking passwords in AUREVANT forms.
- [ ] Keep checkout and payment collection disabled until end-to-end tests and legal approval pass.

## Current deployment note
GitHub source changes have been committed to `main`. Render deployment of the latest commit must be confirmed separately in the Render dashboard before considering the changes live.
