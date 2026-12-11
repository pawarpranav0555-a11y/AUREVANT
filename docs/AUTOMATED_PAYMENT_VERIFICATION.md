# AUREVANT automated winner-payment verification

Status: implementation specification; this document does not mean checkout or webhooks are deployed.

## Goal
Winner payment must be verified automatically without an administrator manually approving each transaction. Only a server-verified, successful payment may change a brand's paid status or make its campaign eligible for activation.

## Required flow
1. Auction close is performed by trusted server/database logic. The highest valid accepted INR bid is selected and locked as the campaign's winning bid.
2. Only the authenticated owner/member of that winning brand may initiate checkout for that campaign.
3. The server loads the winning bid from the database. It never accepts an amount, currency, brand, campaign, or winning-bid identity supplied by the browser as authoritative.
4. The server creates a Cashfree order in INR for the exact winning bid amount and persists a pending payment row linked to source_bid_id and the provider order ID. Use an idempotency key and stable internal order reference.
5. Browser opens Cashfree hosted checkout using the returned payment_session_id. The browser return page displays a pending/processing state and asks the server for status; browser redirect is not proof of payment.
6. Cashfree sends a webhook to a dedicated Supabase Edge Function. The function reads the raw request body, verifies x-webhook-signature using x-webhook-timestamp and the Cashfree secret, and only then parses and processes the event.
7. The webhook handler validates provider order ID, internal payment row, exact INR amount, currency, payment ID, and successful terminal payment status. It rejects mismatches and records them for investigation.
8. Processing is idempotent: duplicate webhook deliveries must not create duplicate payments, duplicate activation, or duplicate notifications. Persist provider event/payment identifiers with unique constraints.
9. A successful payment is committed transactionally. Only then mark the payment succeeded/verified and move the eligible campaign to active/paid according to the approved campaign workflow.
10. The verified brand appears automatically in the paid/verified public listing through a database-backed read model. Never publish pending, failed, refunded, disputed, or unverified payments.
11. Notify the advertiser and platform operator automatically after the database transaction commits. Notification failure must not roll back a valid payment; retry notifications separately.
12. Run reconciliation against Cashfree's server-side order/payment status API for delayed or missing webhooks. Never infer success from the browser.
13. Refund, chargeback, dispute, and reversal events must update paid status and campaign eligibility according to published terms; retain an audit trail.

## Admin role
Admin can inspect payment status, provider references, timestamps, reconciliation state, and exceptions. Admin is not required to approve ordinary successful payments. Manual intervention is limited to mismatches, disputes, refunds, webhook failures, and reconciliation exceptions.

## Security and reliability requirements
- Cashfree App ID and Secret Key are server-side secrets only; never expose them in HTML, JavaScript, GitHub, logs, or chat.
- Use Supabase Edge Functions for order creation and webhook processing.
- Order creation requires a valid Supabase user JWT and authorization against the winning brand membership.
- Webhook endpoint may be public at the transport layer but must verify Cashfree's signature before processing any payload.
- Use database transactions, unique constraints, idempotency keys, strict amount/currency checks, and audit events.
- Keep all payment writes server-side. Browser clients must not be able to mark a payment successful or activate a campaign.
- Do not enable production collection until Cashfree confirms that the merchant profile and this auction/advertising business model are approved for the intended payment flow.
- Sandbox tests must cover success, failure, pending, duplicate webhook, invalid signature, amount mismatch, wrong order, delayed webhook, refund, and concurrent checkout attempts.

## Current launch limitation
The current AUREVANT Cashfree profile was reported by Cashfree as not eligible for International Payment Gateway. Domestic PG was described as active with limited access/current transaction limit. Production use must stay within the exact payment modes, limits, and business model approved by Cashfree. Do not enable international checkout until explicit written approval is received.

## Required secrets (set in Supabase project secrets, not in source)
- CASHFREE_CLIENT_ID
- CASHFREE_CLIENT_SECRET
- CASHFREE_ENV (sandbox or production)
- CASHFREE_API_VERSION (currently documented as 2025-01-01; confirm against Cashfree account/API docs at deployment)

## Release gates
- Confirm legal entity name and required legal/contact details on the website.
- Confirm Cashfree approval and production credentials for this exact business model.
- Implement and deploy the authenticated create-order function and signed webhook function.
- Implement the database transaction/RPC that atomically verifies payment and activates the campaign.
- Implement public paid-brand listing based only on verified, non-refunded successful payments.
- Implement advertiser status page and admin exception/reconciliation view.
- Complete sandbox and production smoke tests and record evidence before accepting real payments.
