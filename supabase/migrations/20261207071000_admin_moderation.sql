-- AUREVANT restricted administrator moderation and audit workflows.
-- Admin access requires trusted Supabase app_metadata.role = 'admin'.
create table if not exists public.admin_audit_log (
 id bigint generated always as identity primary key,
 actor_user_id uuid not null references auth.users(id),
 action text not null check (char_length(action) between 3 and 80),
 target_table text not null check (target_table in ('brands','campaign_briefs','auctions')),
 target_id uuid not null,
 details jsonb not null default '{}'::jsonb,
 created_at timestamptz not null default now()
);
alter table public.admin_audit_log enable row level security;
create policy aurevant_admin_read_all_brands on public.brands for select to authenticated using ((select auth.jwt() -> 'app_metadata' ->> 'role') = 'admin');
create policy aurevant_admin_update_brand_status on public.brands for update to authenticated using ((select auth.jwt() -> 'app_metadata' ->> 'role') = 'admin') with check ((select auth.jwt() -> 'app_metadata' ->> 'role') = 'admin');
revoke update on public.brands from anon, authenticated;
grant update (verification_status) on public.brands to authenticated;
create policy aurevant_admin_read_campaign_briefs on public.campaign_briefs for select to authenticated using ((select auth.jwt() -> 'app_metadata' ->> 'role') = 'admin');
create policy aurevant_admin_update_campaign_briefs on public.campaign_briefs for update to authenticated using ((select auth.jwt() -> 'app_metadata' ->> 'role') = 'admin') with check ((select auth.jwt() -> 'app_metadata' ->> 'role') = 'admin');
create policy aurevant_admin_read_audit_log on public.admin_audit_log for select to authenticated using ((select auth.jwt() -> 'app_metadata' ->> 'role') = 'admin');
create policy aurevant_admin_insert_audit_log on public.admin_audit_log for insert to authenticated with check (actor_user_id = (select auth.uid()) and (select auth.jwt() -> 'app_metadata' ->> 'role') = 'admin');
create policy aurevant_admin_insert_activity_events on public.activity_events for insert to authenticated with check ((select auth.jwt() -> 'app_metadata' ->> 'role') = 'admin');
grant select,insert on public.admin_audit_log to authenticated;
grant usage,select on sequence public.admin_audit_log_id_seq to authenticated;
grant insert on public.activity_events to authenticated;
create or replace function public.admin_review_brand(p_brand_id uuid,p_status text,p_note text default null)
returns void language plpgsql security invoker set search_path=pg_catalog,public,auth as $function$
declare v_user_id uuid:=auth.uid(); v_old_status text; v_brand_name text;
begin
 if v_user_id is null or (auth.jwt()->'app_metadata'->>'role') is distinct from 'admin' then raise exception 'Administrator access required' using errcode='42501'; end if;
 if p_status not in ('pending','verified','rejected','suspended') then raise exception 'Invalid brand review status' using errcode='22023'; end if;
 if p_note is not null and char_length(p_note)>1000 then raise exception 'Review note is too long' using errcode='22023'; end if;
 select verification_status,display_name into v_old_status,v_brand_name from public.brands where id=p_brand_id for update;
 if not found then raise exception 'Brand not found' using errcode='P0002'; end if;
 update public.brands set verification_status=p_status,updated_at=now() where id=p_brand_id;
 insert into public.admin_audit_log(actor_user_id,action,target_table,target_id,details) values(v_user_id,'brand_status_changed','brands',p_brand_id,jsonb_build_object('from',v_old_status,'to',p_status,'note',coalesce(p_note,'')));
 if p_status='verified' and v_old_status is distinct from 'verified' then insert into public.activity_events(brand_id,event_type,public_summary,source_record_id) values(p_brand_id,'brand_verified',v_brand_name||' was verified on AUREVANT',p_brand_id); end if;
end;$function$;
create or replace function public.admin_review_campaign_brief(p_brief_id uuid,p_status text,p_note text default null)
returns void language plpgsql security invoker set search_path=pg_catalog,public,auth as $function$
declare v_user_id uuid:=auth.uid();
begin
 if v_user_id is null or (auth.jwt()->'app_metadata'->>'role') is distinct from 'admin' then raise exception 'Administrator access required' using errcode='42501'; end if;
 if p_status not in ('approved','archived','submitted_for_review') then raise exception 'Invalid campaign brief review status' using errcode='22023'; end if;
 if p_note is not null and char_length(p_note)>1000 then raise exception 'Review note is too long' using errcode='22023'; end if;
 update public.campaign_briefs set status=p_status,updated_at=now() where id=p_brief_id;
 if not found then raise exception 'Campaign brief not found' using errcode='P0002'; end if;
 insert into public.admin_audit_log(actor_user_id,action,target_table,target_id,details) values(v_user_id,'campaign_brief_status_changed','campaign_briefs',p_brief_id,jsonb_build_object('status',p_status,'note',coalesce(p_note,'')));
end;$function$;
revoke all on function public.admin_review_brand(uuid,text,text) from public,anon;
revoke all on function public.admin_review_campaign_brief(uuid,text,text) from public,anon;
grant execute on function public.admin_review_brand(uuid,text,text) to authenticated;
grant execute on function public.admin_review_campaign_brief(uuid,text,text) to authenticated;
