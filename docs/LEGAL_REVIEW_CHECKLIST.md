# AUREVANT legal and merchant-readiness checklist

This is an operational checklist, not legal advice. The public HTML pages are pre-launch drafts and must not be represented as final legal policies.

## Operator identity
- [ ] Confirm legal entity / proprietor name and jurisdiction.
- [ ] Confirm registered address, registration details and tax registrations as applicable.
- [ ] Publish monitored business and support email addresses.
- [ ] Identify grievance / privacy contact and required response process.
- [ ] Ensure website operator identity matches merchant KYC and bank account records.

## Advertising service definition
- [ ] Specify exact ad inventory, placement, dimensions, creative formats and visibility.
- [ ] Specify campaign start, end, duration, impression/placement commitments and proof of delivery.
- [ ] Finalize auction closing and tie-handling rules.
- [ ] Finalize winner notification, payment deadline and non-payment handling.
- [ ] Finalize cancellation, refunds, disputes, chargebacks and taxes.
- [ ] Publish prohibited-content and advertiser verification rules.

## India and cross-border review
- [ ] Obtain qualified advice on entity, GST, place of supply, invoices and tax treatment.
- [ ] Review export-of-services / LUT and FEMA implications for overseas advertisers where relevant.
- [ ] Review consumer protection, advertising standards, privacy / DPDP, cookies and grievance obligations.
- [ ] Review sanctions, restricted categories, IP rights and cross-border payment eligibility.
- [ ] Obtain written payment-provider confirmation that the exact auction/advertising model is supported.

## Payment readiness
- [ ] Merchant KYC approved and website reviewed by provider.
- [ ] Hosted/tokenized checkout; no card or UPI credentials stored by AUREVANT.
- [ ] Server-created orders and signed webhook verification using raw request body.
- [ ] Server-side payment status verification, idempotency and reconciliation.
- [ ] Refund / chargeback processing and audit trail.
- [ ] Keep live checkout disabled until every gate is passed.

## Technical release gates
- [ ] Supabase project provisioned, migrations applied and SQL tested.
- [ ] FX source, rate, timestamp, launch rate and rounding method documented.
- [ ] Test opening bid, every increment boundary, concurrency and idempotent retry.
- [ ] Implement authentication, advertiser ownership and admin RBAC.
- [ ] Implement moderation, rate limits, backups, monitoring and incident response.
- [ ] Verify no fabricated public activity or paid-directory entries.
- [ ] Security and production readiness review completed.
