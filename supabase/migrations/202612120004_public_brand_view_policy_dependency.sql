-- The public brands RLS policy contains an EXISTS check against advertiser_members.
-- Granting table SELECT lets Postgres evaluate that policy for anonymous reads.
-- RLS intentionally has no anon SELECT policy on advertiser_members, so anon sees zero membership rows.
GRANT SELECT ON TABLE public.advertiser_members TO anon;