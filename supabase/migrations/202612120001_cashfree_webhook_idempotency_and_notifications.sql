-- Durable idempotency and notification outbox foundations for automated Cashfree processing.
create table if not exists public.payment_webhook_events (
  id uuid primary key default gen_random_uuid(),
  provider text not null default 'cashfree',
  provider_event_id text,
  provider_order_id text not null,
  provider_payment_id text,
  event_type text not null,
  signature_verified boolean not null default false,
  processing_status text not null default 'received'
    check (processing_status in ('received','processed','ignored','failed','needs_review')),
  payload_sha256 text not null,
  received_at timestamptz not null default now(),
  processed_at timestamptz,
  error_code text,
  error_message text
);
create unique index if not exists payment_webhook_events_provider_event_uidx
  on public.payment_webhook_events(provider, provider_event_id)
  where provider_event_id is not null;
create index if not exists payment_webhook_events_order_idx
  on public.payment_webhook_events(provider, provider_order_id, received_at desc);

create table if not exists public.payment_notification_outbox (
  id uuid primary key default gen_random_uuid(),
  payment_id uuid not null references public.payments(id) on delete restrict,
  notification_type text not null
    check (notification_type in ('advertiser_payment_verified','operator_payment_verified','payment_attention_required')),
  destination text not null,
  payload jsonb not null default '{}'::jsonb,
  delivery_status text not null default 'queued'
    check (delivery_status in ('queued','sending','sent','failed')),
  attempt_count integer not null default 0 check (attempt_count >= 0),
  next_attempt_at timestamptz not null default now(),
  sent_at timestamptz,
  last_error text,
  created_at timestamptz not null default now(),
  unique(payment_id, notification_type, destination)
);
create index if not exists payment_notification_outbox_due_idx
  on public.payment_notification_outbox(delivery_status, next_attempt_at)
  where delivery_status in ('queued','failed');

alter table public.payment_webhook_events enable row level security;
alter table public.payment_notification_outbox enable row level security;
revoke all on public.payment_webhook_events from anon, authenticated;
revoke all on public.payment_notification_outbox from anon, authenticated;
