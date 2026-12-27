CREATE EXTENSION IF NOT EXISTS pgcrypto;

INSERT INTO atlas.kullanici (ad_soyad, eposta, telefon, sifre_hash, rol, sehir_id)
SELECT v.ad_soyad, v.eposta, v.telefon, crypt(v.sifre, gen_salt('bf')), v.rol, s.sehir_id
FROM (VALUES
    ('Çağan Enes Şimşek', 'cagan.simsek@datatlas.dev',  '05321112233', 'demo_admin_123',   'admin',           NULL),
    ('Çınar Can Mızrak',  'cinar.mizrak@datatlas.dev',  '05334445566', 'demo_analist_123', 'analist',         NULL),
    ('Harun Aydemir',     'harun.aydemir@datatlas.dev', '05357778899', 'demo_ist_123',     'sehir_yetkilisi', 'IST'),
    ('İbrahim Ethem Erarslan', 'ibrahim.erarslan@datatlas.dev', '12125550147', 'demo_nyc_123',     'sehir_yetkilisi', 'NYC')
) AS v(ad_soyad, eposta, telefon, sifre, rol, sehir_kod)
LEFT JOIN atlas.sehir s ON s.kod = v.sehir_kod
ON CONFLICT (eposta) DO NOTHING;

CREATE OR REPLACE VIEW atlas.v_kullanici_maskeli AS
SELECT
    k.kullanici_id,
    k.ad_soyad,
    atlas.fn_maskele_eposta(k.eposta)   AS eposta,
    atlas.fn_maskele_telefon(k.telefon) AS telefon,
    k.rol,
    s.kod AS sehir_kod,
    k.aktif,
    k.olusturma_zamani
FROM atlas.kullanici k
LEFT JOIN atlas.sehir s ON s.sehir_id = k.sehir_id;

REVOKE ALL ON atlas.kullanici FROM datatlas_analist, datatlas_sehir_yetkilisi;
GRANT SELECT (kullanici_id, ad_soyad, rol, sehir_id, aktif, olusturma_zamani) ON atlas.kullanici TO datatlas_analist;
GRANT SELECT ON atlas.v_kullanici_maskeli TO datatlas_analist;
GRANT SELECT, INSERT, UPDATE, DELETE ON atlas.kullanici, atlas.v_kullanici_maskeli, atlas.yetki_sehir TO datatlas_admin;
