CREATE MATERIALIZED VIEW IF NOT EXISTS atlas.mv_sehir_saatlik AS
SELECT i.sehir_id, y.tarih, y.saat, SUM(y.yolcu)::BIGINT AS yolcu
FROM atlas.saatlik_yolculuk y
JOIN atlas.istasyon i USING (istasyon_id)
GROUP BY i.sehir_id, y.tarih, y.saat
WITH DATA;

CREATE UNIQUE INDEX IF NOT EXISTS ux_mv_sehir_saatlik ON atlas.mv_sehir_saatlik (sehir_id, tarih, saat);

CREATE MATERIALIZED VIEW IF NOT EXISTS atlas.mv_istasyon_gunluk AS
SELECT y.istasyon_id, y.tarih, SUM(y.yolcu)::BIGINT AS yolcu
FROM atlas.saatlik_yolculuk y
GROUP BY y.istasyon_id, y.tarih
WITH DATA;

CREATE UNIQUE INDEX IF NOT EXISTS ux_mv_istasyon_gunluk ON atlas.mv_istasyon_gunluk (istasyon_id, tarih);

CREATE OR REPLACE PROCEDURE atlas.sp_mv_yenile()
LANGUAGE plpgsql
AS $$
DECLARE
    v_baslangic TIMESTAMPTZ := clock_timestamp();
BEGIN
    REFRESH MATERIALIZED VIEW CONCURRENTLY atlas.mv_sehir_saatlik;
    REFRESH MATERIALIZED VIEW CONCURRENTLY atlas.mv_istasyon_gunluk;
    INSERT INTO atlas.yukleme_log (tablo, satir, sure_ms)
    VALUES (
        'mv_yenile',
        (SELECT COUNT(*) FROM atlas.mv_sehir_saatlik) + (SELECT COUNT(*) FROM atlas.mv_istasyon_gunluk),
        EXTRACT(MILLISECONDS FROM clock_timestamp() - v_baslangic)
    );
END;
$$;

GRANT SELECT ON atlas.mv_sehir_saatlik, atlas.mv_istasyon_gunluk TO datatlas_admin, datatlas_analist, datatlas_api;
GRANT EXECUTE ON PROCEDURE atlas.sp_mv_yenile() TO datatlas_admin;
