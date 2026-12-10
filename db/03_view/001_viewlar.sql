CREATE OR REPLACE VIEW atlas.v_saatlik_profil
WITH (security_invoker = true) AS
WITH gunluk AS (
    SELECT i.sehir_id, y.tarih, y.saat, SUM(y.yolcu) AS yolcu
    FROM atlas.saatlik_yolculuk y
    JOIN atlas.istasyon i USING (istasyon_id)
    GROUP BY i.sehir_id, y.tarih, y.saat
)
SELECT
    s.kod AS sehir_kod,
    CASE WHEN EXTRACT(ISODOW FROM g.tarih) IN (6, 7) THEN 'hafta_sonu' ELSE 'hafta_ici' END AS gun_tipi,
    g.saat,
    ROUND(AVG(g.yolcu))::BIGINT AS ortalama_yolcu,
    ROUND(100.0 * SUM(g.yolcu) / SUM(SUM(g.yolcu)) OVER (
        PARTITION BY s.kod, CASE WHEN EXTRACT(ISODOW FROM g.tarih) IN (6, 7) THEN 'hafta_sonu' ELSE 'hafta_ici' END
    ), 2) AS gun_icindeki_pay
FROM gunluk g
JOIN atlas.sehir s USING (sehir_id)
GROUP BY s.kod, gun_tipi, g.saat;

CREATE OR REPLACE VIEW atlas.v_gece_endeksi
WITH (security_invoker = true) AS
SELECT
    s.kod AS sehir_kod,
    b.ad AS bolge,
    SUM(y.yolcu) AS toplam_yolcu,
    SUM(y.yolcu) FILTER (WHERE y.saat BETWEEN 0 AND 4) AS gece_yolcu,
    ROUND(100.0 * SUM(y.yolcu) FILTER (WHERE y.saat BETWEEN 0 AND 4) / NULLIF(SUM(y.yolcu), 0), 3) AS gece_endeksi
FROM atlas.saatlik_yolculuk y
JOIN atlas.istasyon i USING (istasyon_id)
JOIN atlas.bolge b    ON b.bolge_id = i.bolge_id
JOIN atlas.sehir s    ON s.sehir_id = i.sehir_id
GROUP BY s.kod, b.ad;

CREATE OR REPLACE VIEW atlas.v_zirve_saatleri
WITH (security_invoker = true) AS
WITH saatlik AS (
    SELECT y.istasyon_id, y.saat, SUM(y.yolcu)::NUMERIC / COUNT(DISTINCT y.tarih) AS ortalama_yolcu
    FROM atlas.saatlik_yolculuk y
    WHERE EXTRACT(ISODOW FROM y.tarih) BETWEEN 1 AND 5
    GROUP BY y.istasyon_id, y.saat
),
sirali AS (
    SELECT *, ROW_NUMBER() OVER (PARTITION BY istasyon_id ORDER BY ortalama_yolcu DESC) AS sira
    FROM saatlik
)
SELECT
    s.kod AS sehir_kod,
    i.istasyon_id,
    i.ad AS istasyon,
    b.ad AS bolge,
    z.saat AS zirve_saati,
    ROUND(z.ortalama_yolcu) AS zirve_ortalama_yolcu
FROM sirali z
JOIN atlas.istasyon i USING (istasyon_id)
JOIN atlas.bolge b ON b.bolge_id = i.bolge_id
JOIN atlas.sehir s ON s.sehir_id = i.sehir_id
WHERE z.sira = 1;

CREATE OR REPLACE VIEW atlas.v_hava_etkisi
WITH (security_invoker = true) AS
WITH gunluk_yolcu AS (
    SELECT i.sehir_id, y.tarih, SUM(y.yolcu) AS yolcu
    FROM atlas.saatlik_yolculuk y
    JOIN atlas.istasyon i USING (istasyon_id)
    GROUP BY i.sehir_id, y.tarih
),
gunluk_hava AS (
    SELECT sehir_id, tarih, SUM(yagis_mm) AS yagis_mm, AVG(sicaklik_c) AS ort_sicaklik
    FROM atlas.hava_durumu
    GROUP BY sehir_id, tarih
),
siniflanmis AS (
    SELECT
        y.sehir_id,
        CASE WHEN EXTRACT(ISODOW FROM y.tarih) IN (6, 7) THEN 'hafta_sonu' ELSE 'hafta_ici' END AS gun_tipi,
        CASE
            WHEN h.yagis_mm >= 10 THEN 'cok_yagisli'
            WHEN h.yagis_mm >= 1  THEN 'yagisli'
            ELSE 'kuru'
        END AS hava,
        y.yolcu,
        h.ort_sicaklik
    FROM gunluk_yolcu y
    JOIN gunluk_hava h USING (sehir_id, tarih)
    WHERE NOT EXISTS (
        SELECT 1 FROM atlas.ozel_gun o
        WHERE o.sehir_id = y.sehir_id AND o.tarih = y.tarih AND o.tur <> 'anomali'
    )
)
SELECT
    s.kod AS sehir_kod,
    c.gun_tipi,
    c.hava,
    COUNT(*) AS gun_sayisi,
    ROUND(AVG(c.yolcu)) AS ortalama_gunluk_yolcu,
    ROUND(AVG(c.ort_sicaklik), 1) AS ortalama_sicaklik,
    ROUND(100.0 * (AVG(c.yolcu) / AVG(AVG(c.yolcu)) FILTER (WHERE c.hava = 'kuru')
          OVER (PARTITION BY s.kod, c.gun_tipi) - 1), 1) AS kuru_gune_gore_fark_yuzde
FROM siniflanmis c
JOIN atlas.sehir s USING (sehir_id)
GROUP BY s.kod, c.gun_tipi, c.hava;

CREATE OR REPLACE VIEW atlas.v_haftalik_ritim
WITH (security_invoker = true) AS
WITH gunluk AS (
    SELECT i.sehir_id, y.tarih, SUM(y.yolcu) AS yolcu
    FROM atlas.saatlik_yolculuk y
    JOIN atlas.istasyon i USING (istasyon_id)
    GROUP BY i.sehir_id, y.tarih
)
SELECT
    s.kod AS sehir_kod,
    EXTRACT(ISODOW FROM g.tarih)::SMALLINT AS gun_no,
    (ARRAY['Pazartesi', 'Salı', 'Çarşamba', 'Perşembe', 'Cuma', 'Cumartesi', 'Pazar'])[EXTRACT(ISODOW FROM g.tarih)] AS gun,
    ROUND(AVG(g.yolcu)) AS ortalama_gunluk_yolcu,
    ROUND(100.0 * AVG(g.yolcu) / AVG(AVG(g.yolcu)) OVER (PARTITION BY s.kod), 1) AS haftalik_ortalamaya_gore_yuzde
FROM gunluk g
JOIN atlas.sehir s USING (sehir_id)
GROUP BY s.kod, gun_no, gun;
