WITH changes(pointer, new_url) AS (
  VALUES
    ('src/assets/home-thumbs/temu-tarung-instagram.webp.asset.json','/__l5e/assets-v1/e4c83a5e-fc56-49a6-a339-44f09073c735/00-temu-tarung-instagram.webp'),
    ('src/assets/kalamuda-kegiatan-basecamp.jpg.asset.json','/__l5e/assets-v1/9efb1c62-8fd3-4419-8577-794a906c9200/01-kalamuda-kegiatan-basecamp.jpg'),
    ('src/assets/kalamuda-kegiatan-good-story-cafe.jpg.asset.json','/__l5e/assets-v1/8b86714f-d4d8-4b4c-99e4-1427ff1574fe/02-kalamuda-kegiatan-good-story-cafe.jpg'),
    ('src/assets/kalamuda-kegiatan-hunting-foto.jpg.asset.json','/__l5e/assets-v1/07a9a4ea-fd07-438d-8b0a-e3931f004f22/03-kalamuda-kegiatan-hunting-foto.jpg'),
    ('src/assets/kalamuda-kegiatan-nongkrong-outdoor.jpg.asset.json','/__l5e/assets-v1/1736524d-b48d-4b81-a907-285b9d135482/04-kalamuda-kegiatan-nongkrong-outdoor.jpg'),
    ('src/assets/lomba/jaipong-keser-bojong.mp3.asset.json','/__l5e/assets-v1/e199aa7c-7ebc-44d4-805a-493e26c7dc80/05-jaipong-keser-bojong.mp3'),
    ('src/assets/pahlawan-bumi.webp.asset.json','/__l5e/assets-v1/056c53ce-bb4d-4c13-8a4f-182884b3c2cf/06-pahlawan-bumi.webp'),
    ('src/assets/raksa-pelajar-poster.webp.asset.json','/__l5e/assets-v1/52a9202f-03eb-4b37-8306-c81fb4cef174/07-raksa-pelajar-poster.webp'),
    ('src/assets/raksa-produk-buku.webp.asset.json','/__l5e/assets-v1/56b9f94c-cd47-4535-8a5b-abb594691027/08-raksa-produk-buku.webp'),
    ('src/assets/raksa-produk-kompos.webp.asset.json','/__l5e/assets-v1/a0aed2fc-51df-4d69-a801-d68abc4f18d9/09-raksa-produk-kompos.webp'),
    ('src/assets/raksa-produk-kursi.webp.asset.json','/__l5e/assets-v1/8376e16e-f5dc-4af4-912e-6c6905c3a7f3/10-raksa-produk-kursi.webp'),
    ('src/assets/raksa-produk-pot.webp.asset.json','/__l5e/assets-v1/fc30ed25-df6a-4910-991d-35f7f8d32686/11-raksa-produk-pot.webp'),
    ('src/assets/raksa-produk-tas.webp.asset.json','/__l5e/assets-v1/8d3eb5a7-6b84-4065-898a-4169c095bc76/12-raksa-produk-tas.webp'),
    ('src/assets/raksa-produk-tatakan.webp.asset.json','/__l5e/assets-v1/34caa641-e357-46d6-9ca4-afb5f9c545d3/13-raksa-produk-tatakan.webp'),
    ('src/assets/tahun-baru-busana-gambyong.webp.asset.json','/__l5e/assets-v1/6fd8216b-40bd-4ac5-81fb-0e8a10b42a9b/14-tahun-baru-busana-gambyong.webp'),
    ('src/assets/tahun-baru-busana-pendet.webp.asset.json','/__l5e/assets-v1/5b58dbab-b0bf-48ce-9d48-eccc0eda22ee/15-tahun-baru-busana-pendet.webp'),
    ('src/assets/tahun-baru-busana-sajojo.webp.asset.json','/__l5e/assets-v1/946302d5-2943-469d-ba16-b454eeeac4cd/16-tahun-baru-busana-sajojo.webp'),
    ('src/assets/tahun-baru-penutup-penari.jpeg.asset.json','/__l5e/assets-v1/cc4a82e2-17f6-4b47-9695-dcd60e5aca28/17-tahun-baru-penutup-penari.jpeg'),
    ('src/assets/tahun-baru-sampul-penari.webp.asset.json','/__l5e/assets-v1/a1def937-60c9-4bf4-8311-6bb360293a04/18-tahun-baru-sampul-penari.webp'),
    ('src/assets/temu-tarung-instagram.webp.asset.json','/__l5e/assets-v1/eabe0857-5a8e-4fc7-88b9-a3aaf58f0a70/19-temu-tarung-instagram.webp'),
    ('src/assets/videos/kala-muda-welcome-hd.mp4.asset.json','/__l5e/assets-v1/1d903011-6336-4697-b2d5-01367b1fcd7e/20-kala-muda-welcome-hd.mp4'),
    ('src/assets/videos/kala-muda-welcome-poster.webp.asset.json','/__l5e/assets-v1/6cc42aa0-2add-4f15-b0e9-5cf4d98dcef6/21-kala-muda-welcome-poster.webp'),
    ('src/assets/videos/nail-art-teteh-motor-poster.webp.asset.json','/__l5e/assets-v1/9b3866b0-3946-4775-9044-ab599be8037e/22-nail-art-teteh-motor-poster.webp'),
    ('src/assets/videos/nail-art-teteh-motor.mp4.asset.json','/__l5e/assets-v1/191fba4e-b618-4579-a824-14458d092053/23-nail-art-teteh-motor.mp4')
), rebuilt AS (
  SELECT m.id, jsonb_agg(
    CASE WHEN c.pointer IS NULL THEN e.entry
    ELSE jsonb_set(jsonb_set(e.entry, '{url}', to_jsonb(c.new_url), false), '{source_url}', to_jsonb(c.new_url), false)
    END ORDER BY e.ord
  ) AS manifest
  FROM public.media_archive m
  CROSS JOIN LATERAL jsonb_array_elements(m.manifest) WITH ORDINALITY AS e(entry, ord)
  LEFT JOIN changes c ON c.pointer = e.entry->>'pointer'
  WHERE m.id = 'media-archive'
  GROUP BY m.id
)
UPDATE public.media_archive m SET manifest = r.manifest FROM rebuilt r WHERE m.id = r.id;