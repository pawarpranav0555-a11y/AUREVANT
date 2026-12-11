-- Read-only payment reconciliation view for trusted administrators.
create or replace function public.admin_list_payment_records()
returns table(
 payment_id uuid,
 brand_name text,
 campaign_id uuid,
 payment_status text,
 provider text,
 provider_order_id text,
 provider_payment_id text,
 charged_currency text,
 charged_amount_minor bigint,
 created_at timestamptz,
 verified_at timestamptz,
 refunded_at timestamptz
)
language plpgsql
security definer
set search_path = pg_catalog, public, auth
as $function$
begin
 if coalesce(auth.jwt()->'app_metadata'->>'role','') <> 'admin' then
   raise exception 'Administrator access required' using errcode='42501';
 end if;
 return query
 select p.id, coalesce(b.display_name,'Brand unavailable'), p.campaign_id,
   p.payment_status, p.provider, p.provider_order_id, p.provider_payment_id,
   p.charged_currency::text, p.charged_amount_minor, p.created_at,
   p.verified_at, p.refunded_at
 from public.payments p
 left join public.brands b on b.id=p.brand_id
 order by p.created_at desc
 limit 500;
end;
$function$;
revoke all on function public.admin_list_payment_records() from public, anon;
grant execute on function public.admin_list_payment_records() to authenticated;
