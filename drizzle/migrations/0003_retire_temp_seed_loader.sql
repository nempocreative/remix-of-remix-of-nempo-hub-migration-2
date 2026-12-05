DROP FUNCTION IF EXISTS public._run_seed_loader();
DELETE FROM public._seed_loader;
COMMENT ON TABLE public._seed_loader IS 'DEPRECATED: one-time migration seed loader, unused';