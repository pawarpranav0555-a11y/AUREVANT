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


## Premium advertiser value and global growth layer

The platform must sell a credible advertising outcome and premium presentation, not an unsupported promise of worldwide fame or a guaranteed search-engine position.

### Advertiser conversion experience
- Create a dedicated advertiser landing page explaining the auction, what the winning position includes, what is not guaranteed, verification requirements, campaign process, and how results are measured.
- Provide a clear "For Brands" journey: discover the platform, review rules, create an advertiser account, submit brand details, complete verification, participate in the auction, agree campaign terms, and pay through an approved provider when eligible.
- Add a concise media kit and partnership enquiry route for marketing teams, agencies, and enterprise brands.
- Show real platform status: pre-launch/live/paused/closed auction state, actual current leading bid, last data refresh, and clear empty states. Never use fake urgency, fabricated countdowns, invented competitor activity, or false scarcity.
- Add transparent FAQs covering ranking mechanics, bid versus payment, campaign deliverables, verification, refunds, and reporting.

### Brand profile and spotlight
- Give every approved advertiser a shareable public profile with its verified display name, legal name where appropriate, approved logo, official website, category, country, company description, approved media, and verification status.
- The #1 spotlight should have a distinct premium visual treatment while clearly identifying it as the current AUREVANT auction leader, not the world's number-one company.
- Support brand story, product/service highlights, official social links, campaign dates, and a prominent official-site link. Content must be submitted or approved by the advertiser and moderated before publication.
- Keep current auction rank, historical rank, bid amount, campaign payment amount, and campaign status as separate data fields and labels.
- Preserve the public participation history without implying that an outbid or expired campaign is still active.

### Measurable campaign reporting
- Build an advertiser dashboard with verified profile views, unique visits where privacy-safe, outbound official-site clicks, referral source, country-level aggregates, and campaign date range.
- Use first-party event tracking with consent controls where required. Avoid collecting unnecessary personal data; do not expose visitor-level identities to advertisers.
- Generate a campaign-end report with the reporting period, definitions, impressions/views, clicks, click-through rate where meaningful, top referrers, and country aggregates.
- Label metrics accurately. Distinguish page views from unique visitors, outbound clicks from conversions, and platform-reported activity from independently verified sales.
- Use campaign-specific tagged links so advertisers can measure referrals in their own analytics tools.
- Do not guarantee traffic, sales, press coverage, search rankings, or worldwide recognition. Explain that outcomes depend on audience demand, distribution, campaign duration, and the advertiser's own offer.

### Organic discovery and distribution
- Publish indexable, fast, accessible brand profiles and category/country directory pages with canonical URLs, metadata, Open Graph previews, structured data only where accurate, XML sitemap, and robots directives.
- Create share cards and copyable profile links for advertisers. Add a QR code for approved public profiles when practical.
- Provide editorial-style brand features and a newsroom/announcements section only for factual, approved stories. Clearly label paid/sponsored placements.
- Prepare reusable social post assets and copy for the advertiser to publish. AUREVANT-owned social distribution must be described according to actual channels and audience size, never implied before those channels exist.
- Build an opt-in newsletter for platform updates and featured brand announcements, with unsubscribe and consent records.
- Make the site multilingual-ready, beginning with English and adding languages only after translations and support can be maintained.

### Trust, quality, and enterprise readiness
- Add advertiser identity and authority checks before granting a verified badge. A paid campaign alone must never automatically mean the company is independently verified.
- Add brand impersonation, prohibited-content, sanctions, trademark complaint, takedown, moderation, and appeal workflows.
- Publish clear ad labelling, auction methodology, eligibility rules, campaign deliverables, payment terms, refund/cancellation policy, privacy notice, and contact/grievance details before accepting commercial payments.
- Add uptime/error monitoring, backups, audit logs, rate limiting, bot/abuse controls, and incident response procedures.
- Add an admin review queue for brand submissions, logos, campaign creatives, payment reconciliation, disputes, and directory corrections. Keep immutable audit history for sensitive actions.
- Keep payment processing disabled until provider approval, webhook verification, server-side reconciliation, legal review, and end-to-end tests are complete.

### Revenue model principles
- The auction remains the primary ranking mechanism under the published rules. Do not sell a hidden route to #1 or alter rankings in exchange for a side payment.
- Optional services may be offered separately only when their scope, price, duration, placement, and sponsored status are explicit. Examples for future evaluation: enhanced brand storytelling, creative production, campaign analytics exports, and additional sponsored placements that do not distort the auction leaderboard.
- Never bundle unpriced or undefined services into a winning bid. Publish exactly what the campaign includes before the advertiser commits.
- Separate gross payments, refunds, taxes, provider fees, and net revenue in internal reporting. Never present bids as collected revenue.

### Product quality and performance standards
- Mobile-first responsive experience with accessible contrast, keyboard navigation, semantic headings, reduced-motion support, and clear form validation.
- Optimize Core Web Vitals, image formats/sizes, caching, and page weight. Avoid heavy animation that harms mobile performance.
- Provide clear loading, empty, error, success, and offline states. Do not silently fail on bid or payment actions.
- Add automated tests for bid ordering, simultaneous bids, minimum raise, idempotency, FX conversion, payment webhook replay, refunds, permissions, and public/private data access.
- Add staging and production separation, safe migrations, rollback procedures, and a pre-launch checklist.

## Delivery phases

1. **Trustworthy foundation:** secure advertiser authentication, brand submission and review, server-side auction, transparent rules, and real public ranking.
2. **Commercial readiness:** finalized campaign terms, payment provider approval, verified webhook processing, reconciliation, legal review, and admin operations.
3. **Brand value:** shareable brand profiles, premium spotlight, advertiser dashboard, campaign reporting, and tagged referral links.
4. **Global discovery:** SEO, structured data, directory filters, share cards, multilingual readiness, newsletter, and approved editorial features.
5. **Growth and optimization:** performance monitoring, conversion testing, enterprise media kit, partner outreach, and measured channel expansion.

No phase is considered complete until implemented, tested, and deployed. A specification entry is not evidence that a feature is already live.
