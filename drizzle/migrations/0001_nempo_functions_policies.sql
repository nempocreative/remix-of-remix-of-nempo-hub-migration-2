CREATE OR REPLACE FUNCTION public.has_role(_user_id uuid, _role app_role) RETURNS boolean LANGUAGE sql STABLE SECURITY DEFINER SET search_path TO 'public'
AS $f$ SELECT EXISTS (SELECT 1 FROM public.user_roles WHERE user_id = _user_id AND role = _role) $f$;
REVOKE ALL ON FUNCTION public.has_role(uuid, app_role) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.has_role(uuid, app_role) TO authenticated, service_role;

CREATE OR REPLACE FUNCTION public.is_team_manager() RETURNS boolean LANGUAGE sql STABLE SECURITY DEFINER SET search_path TO 'public'
AS $f$ SELECT EXISTS (SELECT 1 FROM public.team_access_roles r JOIN public.team_members m USING (user_id) WHERE r.user_id = auth.uid() AND r.role = 'manager' AND m.active) $f$;
REVOKE ALL ON FUNCTION public.is_team_manager() FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.is_team_manager() TO authenticated, service_role;

CREATE OR REPLACE FUNCTION public.cek_donasi_bibit(_kode text) RETURNS SETOF donasi_bibit LANGUAGE sql STABLE SECURITY DEFINER SET search_path TO 'public'
AS $f$ SELECT * FROM public.donasi_bibit WHERE kode = _kode LIMIT 1; $f$;
REVOKE ALL ON FUNCTION public.cek_donasi_bibit(text) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.cek_donasi_bibit(text) TO anon, authenticated, service_role;

CREATE OR REPLACE FUNCTION public.team_worksheet_snapshot(_reason text) RETURNS uuid LANGUAGE sql SECURITY DEFINER SET search_path TO 'public'
AS $f$
  WITH ts AS (SELECT to_char(now() AT TIME ZONE 'UTC','YYYY-MM-DD"T"HH24:MI:SS"Z"') AS iso),
  prices AS (
    SELECT coalesce(jsonb_agg(jsonb_build_object(
      'id', p.id, 'sort_order', p.sort_order, 'category', p.category, 'item', p.item,
      'details', p.details, 'price', p.price, 'unit', p.unit, 'notes', p.notes,
      'created_at', to_char(p.created_at AT TIME ZONE 'UTC','YYYY-MM-DD"T"HH24:MI:SS"Z"'),
      'updated_at', to_char(p.updated_at AT TIME ZONE 'UTC','YYYY-MM-DD"T"HH24:MI:SS"Z"')
    ) ORDER BY p.sort_order, p.created_at), '[]'::jsonb) AS arr
    FROM public.team_base_prices p
  ),
  packages AS (
    SELECT coalesce(jsonb_agg(jsonb_build_object(
      'id', k.id, 'name', k.name, 'client', k.client, 'pax', k.pax, 'total', k.total,
      'facilities', k.facilities, 'access_hash', k.access_hash, 'active', k.active,
      'created_at', to_char(k.created_at AT TIME ZONE 'UTC','YYYY-MM-DD"T"HH24:MI:SS"Z"'),
      'options', k.options
    ) ORDER BY k.created_at), '[]'::jsonb) AS arr
    FROM public.team_client_packages k
  ),
  settings AS (
    SELECT coalesce((SELECT s.data FROM public.team_worksheet_settings s ORDER BY s.updated_at DESC LIMIT 1), '{}'::jsonb) AS data
  )
  INSERT INTO public.team_worksheet_backups (reason, payload)
  SELECT _reason, jsonb_build_object(
    'format','nempo-team-worksheet','version',1,'createdAt',ts.iso,
    'prices', prices.arr, 'packages', packages.arr, 'settings', settings.data)
  FROM ts, prices, packages, settings
  RETURNING id;
$f$;
REVOKE ALL ON FUNCTION public.team_worksheet_snapshot(text) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.team_worksheet_snapshot(text) TO service_role;

CREATE OR REPLACE FUNCTION public.create_team_worksheet_backup() RETURNS text LANGUAGE plpgsql SECURITY DEFINER SET search_path TO 'public'
AS $f$
DECLARE new_id uuid;
BEGIN
  IF NOT (public.is_team_manager() OR public.has_role(auth.uid(), 'admin'::public.app_role)) THEN
    RAISE EXCEPTION 'Cadangan hanya dapat dibuat pengelola tim';
  END IF;
  new_id := public.team_worksheet_snapshot('MANUAL');
  RETURN new_id::text;
END;
$f$;
REVOKE ALL ON FUNCTION public.create_team_worksheet_backup() FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.create_team_worksheet_backup() TO anon, authenticated, service_role;

CREATE OR REPLACE FUNCTION public.ggs_receive_booking(payload jsonb, ip_hash text) RETURNS text LANGUAGE plpgsql SECURITY DEFINER SET search_path TO 'public'
AS $f$
DECLARE hits integer;
DECLARE who text;
DECLARE bkey text;
BEGIN
  IF payload IS NULL OR jsonb_typeof(payload) <> 'object' OR NOT (payload ? 'id') THEN
    RAISE EXCEPTION 'Isian booking tidak valid';
  END IF;
  who := coalesce(ip_hash, 'unknown');
  SELECT count(*) INTO hits FROM public.ggs_booking_hits
   WHERE ggs_booking_hits.ip_hash = who AND ggs_booking_hits.created_at > now() - interval '15 minutes';
  IF hits >= 3 THEN RETURN NULL; END IF;
  INSERT INTO public.ggs_booking_hits (ip_hash, created_at) VALUES (who, now());
  bkey := 'booking:' || (payload->>'id');
  INSERT INTO public.ggs_cms (key, data, updated_at)
  VALUES (bkey, payload, now())
  ON CONFLICT (key) DO UPDATE SET data = EXCLUDED.data, updated_at = now();
  RETURN bkey;
END;
$f$;
REVOKE ALL ON FUNCTION public.ggs_receive_booking(jsonb, text) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.ggs_receive_booking(jsonb, text) TO anon, authenticated, service_role;

CREATE OR REPLACE FUNCTION public.grant_allowlisted_admin() RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path TO 'public'
AS $f$
BEGIN
  IF NEW.email_confirmed_at IS NOT NULL AND NEW.email IS NOT NULL
     AND EXISTS (SELECT 1 FROM public.admin_allowlist WHERE email = lower(NEW.email)) THEN
    INSERT INTO public.user_roles (user_id, role) VALUES (NEW.id, 'admin')
    ON CONFLICT (user_id, role) DO NOTHING;
  END IF;
  RETURN NEW;
END;
$f$;
REVOKE ALL ON FUNCTION public.grant_allowlisted_admin() FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.grant_allowlisted_admin() TO service_role;

CREATE OR REPLACE FUNCTION public.hidden_portfolio_event_keys() RETURNS SETOF text LANGUAGE sql STABLE SECURITY DEFINER SET search_path TO 'public'
AS $f$
  SELECT slug FROM public.portfolio_events WHERE NOT active
  UNION
  SELECT builtin_poster FROM public.portfolio_events WHERE NOT active AND builtin_poster IS NOT NULL
$f$;
REVOKE ALL ON FUNCTION public.hidden_portfolio_event_keys() FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.hidden_portfolio_event_keys() TO anon, authenticated, service_role;

CREATE OR REPLACE FUNCTION public.mask_nama(nama text) RETURNS text LANGUAGE sql IMMUTABLE SET search_path TO 'public'
AS $f$
  SELECT CASE WHEN b.bersih = '' THEN ''
         ELSE split_part(b.bersih,' ',1) || coalesce(' ' || (SELECT string_agg(upper(left(w,1)),' ' ORDER BY ord) FROM unnest(string_to_array(b.bersih,' ')) WITH ORDINALITY AS t(w,ord) WHERE ord > 1),'')
  END
  FROM (SELECT trim(regexp_replace(coalesce(nama,''), '[[:space:]]+', ' ', 'g')) AS bersih) b;
$f$;
REVOKE ALL ON FUNCTION public.mask_nama(text) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.mask_nama(text) TO anon, authenticated, service_role;

CREATE OR REPLACE FUNCTION public.open_team_client_package(code text)
 RETURNS TABLE(id uuid, name text, client text, pax integer, total numeric, facilities text[], options jsonb)
 LANGUAGE sql STABLE SECURITY DEFINER SET search_path TO 'public'
AS $f$
  SELECT k.id, k.name, k.client, k.pax, k.total, k.facilities, k.options
  FROM public.team_client_packages k
  WHERE k.active = true
    AND k.access_hash = encode(sha256(convert_to(coalesce(code,''), 'UTF8')), 'hex')
  LIMIT 1;
$f$;
REVOKE ALL ON FUNCTION public.open_team_client_package(text) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.open_team_client_package(text) TO anon, authenticated, service_role;

CREATE OR REPLACE FUNCTION public.peringkat_donasi_bibit(_batas integer DEFAULT 10)
 RETURNS TABLE(peringkat bigint, nama text, jumlah bigint, donasi bigint, terakhir text)
 LANGUAGE sql STABLE SECURITY DEFINER SET search_path TO 'public'
AS $f$
  WITH per_donor AS (
    SELECT d.nama, sum(d.jumlah) AS jumlah, count(*) AS donasi, max(d.dibuat) AS terakhir
    FROM public.donasi_bibit d GROUP BY d.nama
  )
  SELECT row_number() OVER (ORDER BY pd.jumlah DESC, pd.terakhir ASC)::bigint,
         public.mask_nama(pd.nama), pd.jumlah::bigint, pd.donasi::bigint, to_char(pd.terakhir, 'YYYY-MM-DD')
  FROM per_donor pd
  ORDER BY pd.jumlah DESC, pd.terakhir ASC
  LIMIT GREATEST(1, COALESCE(_batas, 10));
$f$;
REVOKE ALL ON FUNCTION public.peringkat_donasi_bibit(integer) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.peringkat_donasi_bibit(integer) TO anon, authenticated, service_role;

CREATE OR REPLACE FUNCTION public.restore_team_worksheet_backup(document jsonb) RETURNS void LANGUAGE plpgsql SECURITY DEFINER SET search_path TO 'public'
AS $f$
DECLARE row record;
BEGIN
  IF NOT (public.is_team_manager() OR public.has_role(auth.uid(), 'admin'::public.app_role)) THEN
    RAISE EXCEPTION 'Pemulihan memerlukan hak pengelola tim';
  END IF;
  IF document IS NULL OR coalesce(document->>'format','') <> 'nempo-team-worksheet'
     OR jsonb_typeof(document->'prices') <> 'array'
     OR jsonb_typeof(document->'packages') <> 'array' THEN
    RAISE EXCEPTION 'Berkas bukan cadangan lembar kerja Nempo Team yang valid';
  END IF;
  PERFORM public.team_worksheet_snapshot('BEFORE_RESTORE');
  FOR row IN SELECT * FROM jsonb_to_recordset(document->'prices') AS x(
      id uuid, sort_order int, category text, item text, details text, price numeric,
      unit text, notes text, created_at timestamptz, updated_at timestamptz)
  LOOP
    INSERT INTO public.team_base_prices (id, sort_order, category, item, details, price, unit, notes, created_at, updated_at)
    VALUES (row.id, row.sort_order, row.category, row.item, row.details, row.price, row.unit, row.notes, row.created_at, row.updated_at)
    ON CONFLICT (id) DO UPDATE SET
      sort_order = EXCLUDED.sort_order, category = EXCLUDED.category, item = EXCLUDED.item,
      details = EXCLUDED.details, price = EXCLUDED.price, unit = EXCLUDED.unit,
      notes = EXCLUDED.notes, updated_at = EXCLUDED.updated_at;
  END LOOP;
  FOR row IN SELECT * FROM jsonb_to_recordset(document->'packages') AS x(
      id uuid, name text, client text, pax int, total numeric, facilities text[],
      access_hash text, active boolean, created_at timestamptz, options jsonb)
  LOOP
    INSERT INTO public.team_client_packages (id, name, client, pax, total, facilities, options, access_hash, active, created_at)
    VALUES (row.id, row.name, row.client, row.pax, row.total, row.facilities, coalesce(row.options,'[]'::jsonb), row.access_hash, row.active, row.created_at)
    ON CONFLICT (id) DO UPDATE SET
      name = EXCLUDED.name, client = EXCLUDED.client, pax = EXCLUDED.pax, total = EXCLUDED.total,
      facilities = EXCLUDED.facilities, options = EXCLUDED.options,
      access_hash = EXCLUDED.access_hash, active = EXCLUDED.active;
  END LOOP;
  INSERT INTO public.team_worksheet_settings (id, data, updated_at)
  VALUES ('aa3cb908-cc34-43f8-8466-54993d20b805', coalesce(document->'settings','{}'::jsonb), now())
  ON CONFLICT (id) DO UPDATE SET data = EXCLUDED.data, updated_at = now();
END;
$f$;
REVOKE ALL ON FUNCTION public.restore_team_worksheet_backup(jsonb) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.restore_team_worksheet_backup(jsonb) TO anon, authenticated, service_role;

CREATE OR REPLACE FUNCTION public.ringkasan_donasi_bibit()
 RETURNS TABLE(total_bibit bigint, total_donasi bigint, total_donor bigint)
 LANGUAGE sql STABLE SECURITY DEFINER SET search_path TO 'public'
AS $f$
  SELECT coalesce(sum(d.jumlah),0)::bigint, count(*)::bigint, count(DISTINCT d.nama)::bigint FROM public.donasi_bibit d;
$f$;
REVOKE ALL ON FUNCTION public.ringkasan_donasi_bibit() FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.ringkasan_donasi_bibit() TO anon, authenticated, service_role;

CREATE TRIGGER on_auth_user_confirmed_grant_admin AFTER INSERT OR UPDATE OF email_confirmed_at ON auth.users FOR EACH ROW EXECUTE FUNCTION public.grant_allowlisted_admin();

DO $$ DECLARE r record; BEGIN
  FOR r IN SELECT * FROM (VALUES
    ('admin_allowlist','Admins manage allowlist'),('banners','Admins manage banners'),('berita','Admins manage berita'),
    ('digital_services','Admins manage digital_services'),('donasi_bibit','Admins manage donations'),('event_tickets','Admins manage event_tickets'),
    ('events','Admins manage events'),('ggs_cms','Admins manage ggs_cms'),('influencers','Admins manage influencers'),
    ('kamus_sunda','Admins manage kamus_sunda'),('kuliner','Admins manage kuliner'),('lomba_pendaftaran','Admins manage lomba registrations'),
    ('media_archive','Admins manage media archive'),('page_content','Admins manage page content'),('partners','Admins manage partners'),
    ('partnership_proposals','Admins manage partnership proposals'),('penginapan','Admins manage penginapan'),('perlombaan','Admins manage perlombaan'),
    ('portfolio_events','Admins manage events'),('price_list','Admins manage price_list'),('profiles','Admins manage profiles'),
    ('promo_banners','Admins manage promo_banners'),('site_settings','Admins manage site_settings'),('talents','Admins manage talents'),
    ('team_access_roles','Admins manage access roles'),('team_base_prices','Admins manage prices'),('team_certificates','Admins manage team_certificates'),
    ('team_client_packages','Admins manage team_client_packages'),('team_documents','Admins manage team_documents'),('team_events','Admins manage team_events'),
    ('team_kpis','Admins manage team_kpis'),('team_members','Admins manage memberships'),('team_messages','Admins manage team_messages'),
    ('team_payroll','Admins manage team_payroll'),('team_people','Admins manage team_people'),('team_private_details','Admins manage team_private_details'),
    ('team_tasks','Admins manage team_tasks'),('team_worksheet_backups','Admins manage team_worksheet_backups'),('team_worksheet_settings','Admins manage worksheet settings'),
    ('transportasi','Admins manage transportasi'),('user_roles','Admins manage roles'),('vouchers','Admins manage vouchers'),
    ('wisata','Admins manage wisata'),('yearbook_photo_submissions','Admins manage yearbook submissions')
  ) AS v(t, n) LOOP
    EXECUTE format('CREATE POLICY %I ON public.%I FOR ALL TO authenticated USING (public.has_role(auth.uid(), ''admin''::app_role)) WITH CHECK (public.has_role(auth.uid(), ''admin''::app_role))', r.n, r.t);
  END LOOP;
END $$;

DO $$ DECLARE t text; BEGIN
  FOREACH t IN ARRAY ARRAY['banners','digital_services','events','influencers','kamus_sunda','kuliner','page_content','partners','penginapan','perlombaan','price_list','promo_banners','transportasi','wisata'] LOOP
    EXECUTE format('CREATE POLICY %I ON public.%I FOR SELECT TO anon, authenticated USING (true)', 'Public can read '||t, t);
  END LOOP;
END $$;
CREATE POLICY "Public can read events" ON public.portfolio_events FOR SELECT TO anon, authenticated USING (true);
CREATE POLICY "Public can read berita" ON public.berita FOR SELECT TO anon USING (true);
CREATE POLICY "Public can read talents" ON public.talents FOR SELECT TO anon, authenticated USING ((active IS TRUE));
CREATE POLICY "Public can read vouchers" ON public.vouchers FOR SELECT TO anon, authenticated USING ((active IS TRUE));
CREATE POLICY "Public can read event_tickets" ON public.event_tickets FOR SELECT TO anon, authenticated USING (((active IS TRUE) AND (EXISTS (SELECT 1 FROM public.events event WHERE ((event.id = event_tickets.event_id) AND (event.active IS TRUE))))));

CREATE POLICY "Admins delete applications" ON public.community_applications FOR DELETE TO authenticated USING (public.has_role(auth.uid(), 'admin'::app_role));
CREATE POLICY "Admins read applications" ON public.community_applications FOR SELECT TO authenticated USING (public.has_role(auth.uid(), 'admin'::app_role));
CREATE POLICY "Admins update applications" ON public.community_applications FOR UPDATE TO authenticated USING (public.has_role(auth.uid(), 'admin'::app_role)) WITH CHECK (public.has_role(auth.uid(), 'admin'::app_role));
CREATE POLICY "Anyone can apply" ON public.community_applications FOR INSERT TO anon, authenticated WITH CHECK ((((char_length(btrim(full_name)) >= 3) AND (char_length(btrim(full_name)) <= 100)) AND (char_length(email) <= 255) AND (email ~ '^[^[:space:]@]+@[^[:space:]@]+\.[^[:space:]@]+$'::text) AND ((char_length(whatsapp) >= 9) AND (char_length(whatsapp) <= 16)) AND (whatsapp ~ '^[0-9+[:space:]-]+$'::text) AND (interest = ANY (ARRAY['Designer'::text, 'Web Developer'::text, 'Content Creator'::text, 'Videografer dan Fotographer'::text, 'Marketing'::text, 'Event Management'::text])) AND (origin_type IS NOT NULL) AND (origin_type = ANY (ARRAY['Sekolah'::text, 'Kuliah'::text, 'Umum'::text])) AND (char_length(COALESCE(origin_name, ''::text)) <= 150) AND ((origin_type = 'Umum'::text) OR (char_length(btrim(COALESCE(origin_name, ''::text))) > 0)) AND (char_length(COALESCE(hobby, ''::text)) <= 200) AND (char_length(COALESCE(reason, ''::text)) <= 1000)));
CREATE POLICY "Anyone can propose a partnership" ON public.partnership_proposals FOR INSERT TO anon, authenticated WITH CHECK ((((char_length(btrim(brand_name)) >= 2) AND (char_length(btrim(brand_name)) <= 120)) AND ((char_length(btrim(contact_name)) >= 2) AND (char_length(btrim(contact_name)) <= 100)) AND (char_length(email) <= 255) AND (email ~ '^[^[:space:]@]+@[^[:space:]@]+\.[^[:space:]@]+$'::text) AND ((char_length(whatsapp) >= 9) AND (char_length(whatsapp) <= 16)) AND (whatsapp ~ '^[0-9+[:space:]-]+$'::text) AND (brand_category = ANY (ARRAY['Kuliner & F&B'::text, 'Kopi & Cafe'::text, 'Fashion & Apparel'::text, 'Kosmetik & Perawatan'::text, 'Ritel & UMKM'::text, 'Teknologi & Aplikasi'::text, 'Pendidikan & Sekolah'::text, 'Instansi & Pemerintah'::text, 'Media & Televisi'::text, 'Lainnya'::text])) AND ((char_length(btrim(collaboration_types)) >= 2) AND (char_length(btrim(collaboration_types)) <= 300)) AND (NOT (EXISTS (SELECT 1 FROM unnest(string_to_array(partnership_proposals.collaboration_types, ','::text)) picked(item) WHERE (btrim(picked.item) <> ALL (ARRAY['Sponsorship acara'::text, 'Sponsorship produk'::text, 'Booth & stand'::text, 'Kerja sama konten'::text, 'Media partner'::text, 'Hadiah & doorprize'::text, 'Lainnya'::text]))))) AND ((budget_range IS NULL) OR (budget_range = ANY (ARRAY['Belum ditentukan'::text, 'Barter produk / jasa'::text, 'Di bawah Rp 5 juta'::text, 'Rp 5 – 15 juta'::text, 'Rp 15 – 30 juta'::text, 'Di atas Rp 30 juta'::text]))) AND (char_length(COALESCE(message, ''::text)) <= 1500) AND (status = 'diajukan'::text)));

CREATE POLICY "Users read own profile" ON public.profiles FOR SELECT TO authenticated USING ((id = auth.uid()));
CREATE POLICY "Users update own profile" ON public.profiles FOR UPDATE TO authenticated USING ((id = auth.uid())) WITH CHECK ((id = auth.uid()));
CREATE POLICY "Members read own access role" ON public.team_access_roles FOR SELECT TO authenticated USING ((user_id = auth.uid()));
CREATE POLICY "Members read own membership" ON public.team_members FOR SELECT TO authenticated USING ((user_id = auth.uid()));
CREATE POLICY "Users read own roles" ON public.user_roles FOR SELECT TO authenticated USING (((user_id = auth.uid()) OR public.has_role(auth.uid(), 'admin'::app_role)));
CREATE POLICY "Active members read prices" ON public.team_base_prices FOR SELECT TO authenticated USING ((EXISTS (SELECT 1 FROM public.team_members m WHERE ((m.user_id = auth.uid()) AND m.active))));
CREATE POLICY "Active members read worksheet settings" ON public.team_worksheet_settings FOR SELECT TO authenticated USING ((EXISTS (SELECT 1 FROM public.team_members m WHERE ((m.user_id = auth.uid()) AND m.active))));
CREATE POLICY "Team access team_worksheet_backups" ON public.team_worksheet_backups FOR SELECT TO authenticated USING (public.is_team_manager());

DO $$ DECLARE t text; BEGIN
  FOREACH t IN ARRAY ARRAY['team_certificates','team_client_packages','team_documents','team_events','team_kpis','team_messages','team_payroll','team_people','team_private_details','team_tasks'] LOOP
    EXECUTE format('CREATE POLICY %I ON public.%I FOR ALL TO authenticated USING ((EXISTS (SELECT 1 FROM public.team_members m WHERE ((m.user_id = auth.uid()) AND m.active)))) WITH CHECK ((EXISTS (SELECT 1 FROM public.team_members m WHERE ((m.user_id = auth.uid()) AND m.active))))', 'Team access '||t, t);
  END LOOP;
END $$;

CREATE POLICY "Admins manage posters and lomba files" ON storage.objects FOR ALL TO authenticated USING (((bucket_id = ANY (ARRAY['event-posters'::text, 'lomba-pendaftaran'::text, 'yearbook-moments'::text])) AND public.has_role(auth.uid(), 'admin'::app_role))) WITH CHECK (((bucket_id = ANY (ARRAY['event-posters'::text, 'lomba-pendaftaran'::text, 'yearbook-moments'::text])) AND public.has_role(auth.uid(), 'admin'::app_role)));
CREATE POLICY "Team members manage team documents" ON storage.objects FOR ALL TO authenticated USING (((bucket_id = 'team-documents'::text) AND (EXISTS (SELECT 1 FROM public.team_members t WHERE ((t.user_id = auth.uid()) AND t.active))))) WITH CHECK (((bucket_id = 'team-documents'::text) AND (EXISTS (SELECT 1 FROM public.team_members t WHERE ((t.user_id = auth.uid()) AND t.active)))));