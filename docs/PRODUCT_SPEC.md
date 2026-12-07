# AUREVANT Product Specification

**Brand:** AUREVANT  
**Tagline:** Own the Spotlight.  
**Positioning:** Premium global advertising auction and verified advertiser directory.

## Product principles
- One global auction ledger. USD is the canonical ledger currency; visitors may view localized INR equivalents.
- No fabricated brands, bids, traffic, testimonials, rankings, payments, or revenue. Empty states must remain honest.
- A bid is not a payment and placing a bid does not charge the bidder.
- Highest valid bid ranks first. Each new valid leader moves prior leaders down.
- Every participating advertiser remains in the permanent public history, including after being outbid or after a campaign ends.
- Distinguish current auction bids from verified amounts actually paid.

## Auction configuration
- Opening bid: USD equivalent of INR 10,000, using a documented, fixed/versioned USD-INR reference rate at launch. Do not assume INR 10,000 equals USD 10,000.
- First accepted bid: exactly ₹10,000.
- Every later bid must be at least ₹1 (100 paise) higher than the current highest accepted INR bid. Any larger amount is allowed; there are no fixed increments or tiers.
- The highest valid bid ranks #1 immediately after atomic server acceptance.
- Bids are recorded commitments in the auction ledger, not payments. The winning advertiser's campaign payment is a separate transaction.
- Store canonical USD values and the FX source, rate, and timestamp used for each displayed conversion.
- Campaign duration, auction closing rules, payment deadline, cancellation, and refund policies remain admin-configurable and must be finalized before launch. Do not invent these policies.

## Public surfaces
1. **Live Auction Ranking:** sorted by current valid bids.
2. **Lifetime Verified Paid Brands Directory:** include only successful, verified, non-refunded payments. Show total paid, participation date, and campaign status.
3. Brand records may show approved logo, brand name, official website, current/latest bid, verified paid amount as a separate field, participation date, rank, and campaign status.
4. Support category browsing, daily/all-time views, ranking panel, and activity history using real data only.

## Payments and trust
- Keep live payments disabled until merchant/provider approval and secure server configuration are complete.
- Never simulate checkout success or label an advertiser as paid based on a browser redirect.
- Future payment flow must use server-created orders, hosted/tokenized checkout, signed webhook verification over the raw request body, server-side status verification, idempotency, and refund/chargeback reconciliation.
- Never collect or store card PAN/CVV, UPI PIN, OTP, bank passwords, or gateway secrets in chat, client code, or ordinary application tables.
- Support Indian and international payment methods only after provider approval and eligibility checks.
- Do not operate an informal escrow. Use an authorized payment provider.
- Before commercial launch, obtain appropriate legal review for entity/KYC, GST and place-of-supply, export/LUT and FEMA implications, taxes, consumer protection, advertising standards, sanctions, privacy/DPDP, cookies, terms, refunds, disputes, and grievance handling.

## Security and implementation requirements
- Server-authoritative bid validation and atomic bid updates to prevent race conditions.
- Authentication and role-based authorization for advertiser and admin functions.
- Auditable bid and payment event history.
- Rate limiting, input validation, abuse prevention, secure secret management, backups, and monitoring.
- Do not expose admin functions or payment credentials to the browser.
- Do not publish this product as transaction-ready until the above controls and operational policies are implemented and tested.

## Launch status
This file records product requirements only. It does not mean the production application, backend, payment integration, legal approvals, or public deployment are complete.
