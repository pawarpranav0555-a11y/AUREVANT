# Cashfree sandbox integration handoff

## Deployed Supabase Edge Functions
- `cashfree-create-order` (JWT required): accepts a campaign_id and 10-digit Indian checkout mobile, authenticates the advertiser, checks membership and the campaign's winning bid, then creates an INR Cashfree order for the exact winning bid amount.
- `cashfree-webhook` (public endpoint, HMAC signature required): verifies Cashfree's signature over timestamp + raw body, records webhook events idempotently, and processes payment status.
- `cashfree-payment-status` (JWT required): lets the authenticated winning brand reconcile an order directly against Cashfree's server-side payments API; it does not trust the browser redirect.

## Webhook URL to register in Cashfree
`https://btbavrsqpsaljarwkxem.supabase.co/functions/v1/cashfree-webhook`

Configure this URL in the Cashfree **Test Environment** first. Subscribe to payment success, failed, user dropped, and pending/attempt events where offered. Do not register production until Cashfree has approved the merchant profile and this business model.

## Supabase function secrets
- `CASHFREE_CLIENT_ID` = Cashfree Test App ID
- `CASHFREE_CLIENT_SECRET` = Cashfree Test Secret Key
- `CASHFREE_ENV` = `sandbox`
- `CASHFREE_API_VERSION` = `2025-01-01` (optional; code default)
Supabase supplies `SUPABASE_URL`, `SUPABASE_ANON_KEY`/publishable key, and `SUPABASE_SERVICE_ROLE_KEY` to Edge Functions. Never expose the service role key or Cashfree secret in browser code.

## Database changes
- `payment_webhook_events`: signed event receipt, dedupe key, processing status and payload digest.
- `payment_notification_outbox`: durable notification queue foundation.
- `payments.provider_session_id` and `checkout_url`: hosted checkout session persistence.
- `payments_one_open_order_per_campaign`: prevents concurrent open orders.
- `confirm_cashfree_winner_payment`: service-role-only transaction that verifies exact INR amount against the winning bid, marks payment succeeded, activates the awaiting-payment campaign, and writes a verified activity event.

## Important release limits
- The functions are deployed, but the public auction remains pre-launch. Domestic checkout is limited to Cashfree methods enabled for this merchant profile; international payments are deferred.
- A campaign must already be in `awaiting_payment` with a valid `winning_bid_id`. Current advertiser workspace and auction launch gates do not yet create this state through a complete live auction close flow.
- The advertiser workspace has a Cashfree winner-checkout panel for confirmed winning campaigns and requests the mobile number needed for Cashfree checkout.
- Notification outbox exists, but email/SMS delivery worker and destinations are not configured.
- Cashfree webhook URL still needs to be registered by the merchant in the Cashfree Test Dashboard.
- Verify the three Cashfree secrets were saved in Supabase. Tooling cannot read secret values or reliably confirm their presence.
- Before any real transaction, test sandbox success, failed, pending, duplicate event, invalid signature, wrong amount, wrong order, and delayed webhook. Then obtain explicit Cashfree production approval and configure separate production credentials.
- Never treat a browser redirect as proof of payment. Public brand/payment listings must derive only from server-verified successful and non-refunded payments.
\n\n## Administrator reconciliation\nThe admin console includes a read-only payment ledger backed by `admin_list_payment_records()`. Access is restricted by the trusted `app_metadata.role=admin` claim. Cashfree settlement-to-bank status must still be reconciled in the merchant dashboard.\n