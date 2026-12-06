REVOKE ALL ON TABLE public.site_settings FROM PUBLIC, anon;
REVOKE ALL ON TABLE public.team_private_details FROM PUBLIC, anon;
GRANT SELECT, INSERT, UPDATE, DELETE ON TABLE public.site_settings TO authenticated;
GRANT SELECT, INSERT, UPDATE, DELETE ON TABLE public.team_private_details TO authenticated;
GRANT ALL ON TABLE public.site_settings TO service_role;
GRANT ALL ON TABLE public.team_private_details TO service_role;
NOTIFY pgrst, 'reload schema';