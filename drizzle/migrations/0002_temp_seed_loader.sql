CREATE TABLE public._seed_loader (id serial PRIMARY KEY, body text NOT NULL);
GRANT ALL ON public._seed_loader TO service_role;
GRANT USAGE ON SEQUENCE public._seed_loader_id_seq TO service_role;
ALTER TABLE public._seed_loader ENABLE ROW LEVEL SECURITY;
CREATE OR REPLACE FUNCTION public._run_seed_loader() RETURNS integer LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, extensions AS $$
DECLARE r record; n int := 0;
BEGIN
  FOR r IN SELECT body FROM public._seed_loader ORDER BY id LOOP
    EXECUTE r.body; n := n + 1;
  END LOOP;
  RETURN n;
END $$;
REVOKE ALL ON FUNCTION public._run_seed_loader() FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public._run_seed_loader() TO service_role;