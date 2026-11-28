-- Safe to run more than once, and a no-op on the live database.

-- 0001's venue_members policies look up venue_members from inside a venue_members policy, which
-- Postgres rejects with "infinite recursion detected in policy for relation venue_members". Every
-- other table's policy reads venue_members too, so on a database built from these migrations no
-- signed-in user could read anything: the Staff App and Admin Portal could not load.
--
-- The fix reads the caller's own memberships through a SECURITY DEFINER function, which skips RLS.
-- The live database already uses its own helper functions and different policies, so this only acts
-- where 0001's recursive policies are present.

DO $migration$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_policies
    WHERE schemaname = 'public'
      AND tablename = 'venue_members'
      AND policyname IN ('Venue members can read membership details', 'Venue owners can manage membership details')
      AND qual LIKE '%FROM venue_members%'
  ) THEN
    RETURN;
  END IF;

  CREATE OR REPLACE FUNCTION public.tapmeza_managed_venue_ids()
  RETURNS SETOF uuid
  LANGUAGE sql STABLE SECURITY DEFINER SET search_path = public
  AS $fn$
    SELECT venue_id FROM public.venue_members
    WHERE user_id = auth.uid() AND role IN ('owner', 'manager')
  $fn$;
  REVOKE ALL ON FUNCTION public.tapmeza_managed_venue_ids() FROM PUBLIC, anon;
  GRANT EXECUTE ON FUNCTION public.tapmeza_managed_venue_ids() TO authenticated;

  DROP POLICY IF EXISTS "Venue members can read membership details" ON venue_members;
  DROP POLICY IF EXISTS "Venue owners can manage membership details" ON venue_members;

  CREATE POLICY "Venue members can read membership details" ON venue_members
    FOR SELECT TO authenticated
    USING (user_id = auth.uid() OR venue_id IN (SELECT public.tapmeza_managed_venue_ids()));

  CREATE POLICY "Venue owners can manage membership details" ON venue_members
    FOR ALL TO authenticated
    USING (venue_id IN (SELECT public.tapmeza_managed_venue_ids()))
    WITH CHECK (venue_id IN (SELECT public.tapmeza_managed_venue_ids()));
END
$migration$;
